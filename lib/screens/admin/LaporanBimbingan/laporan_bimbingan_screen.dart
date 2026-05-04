import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';
import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class LaporanBimbinganScreen extends StatefulWidget {
  const LaporanBimbinganScreen({super.key});

  @override
  State<LaporanBimbinganScreen> createState() => _LaporanBimbinganScreenState();
}

class _LaporanBimbinganScreenState extends State<LaporanBimbinganScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  DateTime? _filterStartDate;
  String _filterJenis = '';
  String _filterJurusan = '';
  List<String> _jenisOptions = [];
  List<String> _jurusanOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _laporanData = [];

  @override
  void initState() {
    super.initState();
    _fetchLaporanData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
    } catch (e) {
      return '-';
    }
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  Future<void> _fetchLaporanData() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/bimbingan'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          final transformedData =
              (result['data'] as List)
                  .map(
                    (item) => {
                      'id': item['id_bimbingan'],
                      'tanggal': _formatDate(item['tanggal']),
                      'originalTanggal':
                          item['tanggal'] != null
                              ? item['tanggal'].toString().split('T')[0]
                              : '',
                      'nis': item['siswa']?['nis'] ?? '-',
                      'namaSiswa': item['siswa']?['nama_siswa'] ?? '-',
                      'jurusan': item['siswa']?['jurusan'] ?? '-',
                      'namaKonselor': item['nama_konselor'] ?? '-',
                      'jenis': item['jenis'] ?? '-',
                      'isi': item['isi'] ?? '-',
                      'tindakan': item['tindakan'] ?? '-',
                      'suratHomeVisit': item['surat_home_visit'],
                      '_sortDate': item['updated_at'] ?? item['created_at'] ?? item['tanggal'] ?? '',
                    },
                  )
                  .toList()
                ..sort((a, b) {
                  final dateA = DateTime.tryParse(a['_sortDate'] ?? '') ?? DateTime(2000);
                  final dateB = DateTime.tryParse(b['_sortDate'] ?? '') ?? DateTime(2000);
                  return dateB.compareTo(dateA); // DESC: terbaru di atas
                });

          setState(() {
            _laporanData = List<Map<String, dynamic>>.from(transformedData);
            _extractJenisOptions();
            _extractJurusanOptions();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching laporan data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Extract unique jenis values from laporan data
  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _laporanData) {
      final jenis = item['jenis']?.toString().trim() ?? '';
      if (jenis.isNotEmpty && jenis != '-') {
        uniqueJenis.add(jenis);
      }
    }
    _jenisOptions = uniqueJenis.toList()..sort();
  }

  /// Extract unique jurusan values from laporan data
  void _extractJurusanOptions() {
    final Set<String> uniqueJurusan = {};
    for (var item in _laporanData) {
      final jurusan = item['jurusan']?.toString().trim() ?? '';
      if (jurusan.isNotEmpty && jurusan != '-') {
        uniqueJurusan.add(jurusan);
      }
    }
    _jurusanOptions = uniqueJurusan.toList()..sort();
  }

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterStartDate = null;
      _filterJenis = '';
      _filterJurusan = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchLaporanData();
  }

  List<Map<String, dynamic>> get _filteredLaporan {
    return _laporanData.where((item) {
      // Search by NIS
      final matchesSearch =
          _searchTerm.isEmpty ||
          item['nis'].toLowerCase().contains(_searchTerm.toLowerCase());

      // Filter by date
      bool matchesDate = true;
      if (_filterStartDate != null) {
        final itemDateStr = item['originalTanggal'] as String;
        if (itemDateStr.isNotEmpty) {
          try {
            final itemDate = DateTime.parse(itemDateStr);
            matchesDate =
                itemDate.isAfter(_filterStartDate!) ||
                itemDate.isAtSameMomentAs(_filterStartDate!);
          } catch (e) {
            matchesDate = true;
          }
        }
      }

      // Filter by jenis
      final matchesJenis =
          _filterJenis.isEmpty || item['jenis'] == _filterJenis;

      // Filter by jurusan
      final matchesJurusan =
          _filterJurusan.isEmpty || item['jurusan'] == _filterJurusan;

      return matchesSearch && matchesDate && matchesJenis && matchesJurusan;
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedLaporan {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredLaporan.length) return [];
    return _filteredLaporan.sublist(
      startIndex,
      endIndex > _filteredLaporan.length ? _filteredLaporan.length : endIndex,
    );
  }

  int get _totalPages =>
      (_filteredLaporan.length / _itemsPerPage).ceil().clamp(1, 999);

  Future<void> _selectStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _filterStartDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.secondary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _filterStartDate = picked;
        _currentPage = 1;
      });
    }
  }

  Widget _buildJenisFilterDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _filterJenis.isEmpty ? null : _filterJenis,
          hint: Text(
            'Semua Jenis',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Semua Jenis', style: TextStyle(fontSize: 13)),
            ),
            ..._jenisOptions.map(
              (jenis) => DropdownMenuItem(
                value: jenis,
                child: Text(
                  jenis,
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged:
              (value) => setState(() {
                _filterJenis = value ?? '';
                _currentPage = 1;
              }),
        ),
      ),
    );
  }

  void _showDetailModal(Map<String, dynamic> laporan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailLaporanBimbinganModal(laporanData: laporan),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Laporan Bimbingan',
      child: Column(
        children: [
          // Statistics Cards
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Bimbingan',
                    _laporanData.length,
                    Icons.assignment_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Data Terfilter',
                    _filteredLaporan.length,
                    Icons.filter_list,
                  ),
                ),
              ],
            ),
          ),

          // Search & Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSearchFilterSection(),
          ),

          // Table/List
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                      ),
                    )
                    : _buildLaporanList(),
          ),

          // Pagination
          if (!_isLoading && _filteredLaporan.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.secondary, AppColors.tertiary],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            onChanged:
                (value) => setState(() {
                  _searchTerm = value;
                  _currentPage = 1;
                }),
            decoration: InputDecoration(
              hintText: 'Cari NIS...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
              suffixIcon:
                  _searchTerm.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchTerm = '';
                            _currentPage = 1;
                          });
                        },
                      )
                      : null,
              filled: true,
              fillColor: const Color(0xFFf8fafc),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Date Filter Row
          Row(
            children: [
              // Start Date
              Expanded(
                child: _buildDateFilterButton(
                  'Dari',
                  _filterStartDate,
                  _selectStartDate,
                ),
              ),
              const SizedBox(width: 8),
              // Jenis Filter
              Expanded(child: _buildJenisFilterDropdown()),
              const SizedBox(width: 8),
              // Reset Button
              GestureDetector(
                onTap: _handleRefresh,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.secondary, AppColors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Jurusan Filter Row
          Row(
            children: [
              Expanded(child: _buildJurusanFilterDropdown()),
              const SizedBox(width: 8),
              // Empty space to align with reset button if needed, or expand fully.
              // We'll just expand the Jurusan to fill the space.
              // Wait, let's keep the layout simple:
            ],
          ),

          // Export Laporan Jurusan Button
          if (_filterJurusan.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _generateJurusanPDF,
                icon: const Icon(Icons.picture_as_pdf, size: 20),
                label: const Text(
                  'Export Laporan Jurusan',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateFilterButton(
    String label,
    DateTime? selectedDate,
    Future<void> Function(BuildContext) onTap,
  ) {
    return GestureDetector(
      onTap: () => onTap(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFe2e8f0)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: AppColors.secondary, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selectedDate != null ? _formatDisplayDate(selectedDate) : label,
                style: TextStyle(
                  color:
                      selectedDate != null
                          ? AppColors.primary
                          : Colors.grey[400],
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selectedDate != null)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _filterStartDate = null;
                    _currentPage = 1;
                  });
                },
                child: Icon(Icons.close, size: 16, color: Colors.grey[400]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLaporanList() {
    if (_filteredLaporan.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey[200]!, Colors.grey[300]!],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off, size: 48, color: Colors.grey[500]),
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada data',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Data laporan tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchLaporanData,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedLaporan.length,
        itemBuilder:
            (context, index) =>
                _buildLaporanCard(_paginatedLaporan[index], index),
      ),
    );
  }

  Future<void> _openDocument(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final url = ApiConfig.fixUrl(path);
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening document: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka dokumen'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLaporanCard(Map<String, dynamic> laporan, int index) {
    final startIndex = (_currentPage - 1) * _itemsPerPage;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showDetailModal(laporan),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - No & Tanggal
                Row(
                  children: [
                    // Number Badge
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          '${startIndex + index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            laporan['namaSiswa'],
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                size: 12,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                laporan['nis'],
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.calendar_today,
                                size: 12,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                laporan['tanggal'],
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _buildJenisBadge(laporan['jenis']),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Info rows
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.school_outlined,
                        laporan['jurusan'],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoChip(
                        Icons.person_outline,
                        laporan['namaKonselor'],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Isi Preview
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFf8fafc),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFe2e8f0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Isi Bimbingan:',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        laporan['isi'],
                        style: TextStyle(color: Colors.grey[700], fontSize: 13),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Action Buttons & Badges
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 12,
                  children: [
                    // Badge
                    if (laporan['suratHomeVisit'] != null && laporan['suratHomeVisit'].toString().isNotEmpty)
                      GestureDetector(
                        onTap: () => _openDocument(laporan['suratHomeVisit']?.toString()),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF10b981), Color(0xFF34d399)],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.description_outlined, size: 14, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'HV Tersedia',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.open_in_new, size: 12, color: Colors.white),
                            ],
                          ),
                        ),
                      )
                    else
                      const SizedBox.shrink(),

                    // Action Buttons
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildActionButton(
                          Icons.visibility,
                          'Lihat',
                          AppColors.secondary,
                          () => _showDetailModal(laporan),
                        ),
                        _buildActionButton(
                          Icons.download,
                          'Export',
                          AppColors.primary,
                          () => _showExportModal(laporan),
                        ),
                        if (laporan['jenis'] == 'Home Visit')
                          _buildActionButton(
                            Icons.cloud_upload,
                            'Upload',
                            const Color(0xFF10b981), // Green color for upload
                            () => _showUploadVisitModal(laporan),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.secondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJenisBadge(String jenis) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFe6f7f8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        jenis,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.8)],
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportModal(Map<String, dynamic> laporan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExportLaporanBimbinganModal(laporanData: laporan),
    );
  }

  void _showUploadVisitModal(Map<String, dynamic> laporan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: UploadVisitModal(
          data: laporan,
          onUploadSuccess: _fetchLaporanData,
        ),
      ),
    );
  }

  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Info text
          Text(
            'Menampilkan ${((_currentPage - 1) * _itemsPerPage) + 1} - ${((_currentPage * _itemsPerPage) > _filteredLaporan.length) ? _filteredLaporan.length : (_currentPage * _itemsPerPage)} dari ${_filteredLaporan.length} data',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
          const SizedBox(height: 12),
          // Pagination buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Previous Button
              GestureDetector(
                onTap:
                    _currentPage > 1
                        ? () => setState(() => _currentPage--)
                        : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient:
                        _currentPage > 1
                            ? const LinearGradient(
                              colors: [AppColors.secondary, AppColors.tertiary],
                            )
                            : null,
                    color: _currentPage > 1 ? null : Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Prev',
                    style: TextStyle(
                      color: _currentPage > 1 ? Colors.white : Colors.grey[400],
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Page Info
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFe2e8f0)),
                ),
                child: Text(
                  '$_currentPage / $_totalPages',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Next Button
              GestureDetector(
                onTap:
                    _currentPage < _totalPages
                        ? () => setState(() => _currentPage++)
                        : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient:
                        _currentPage < _totalPages
                            ? const LinearGradient(
                              colors: [AppColors.secondary, AppColors.tertiary],
                            )
                            : null,
                    color: _currentPage < _totalPages ? null : Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Next',
                    style: TextStyle(
                      color:
                          _currentPage < _totalPages
                              ? Colors.white
                              : Colors.grey[400],
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJurusanFilterDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _filterJurusan.isEmpty ? null : _filterJurusan,
          hint: Text(
            'Semua Jurusan',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Semua Jurusan', style: TextStyle(fontSize: 13)),
            ),
            ..._jurusanOptions.map(
              (jurusan) => DropdownMenuItem(
                value: jurusan,
                child: Text(
                  jurusan,
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged:
              (value) => setState(() {
                _filterJurusan = value ?? '';
                _currentPage = 1;
              }),
        ),
      ),
    );
  }

  Future<void> _generateJurusanPDF() async {
    if (_filterJurusan.isEmpty) return;

    try {
      final dataToExport = _filteredLaporan;
      final now = DateTime.now();
      final bulanIndonesia = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
      final formattedDate = '${now.day} ${bulanIndonesia[now.month - 1]} ${now.year}';

      final ByteData logoData = await rootBundle.load('assets/images/kop_logo.jpg');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoBytes);

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(15 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return [
              // KOP SURAT
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  // Logo
                  pw.Container(
                    width: 65,
                    height: 80,
                    child: pw.Image(logoImage),
                  ),
                  pw.SizedBox(width: 15),
                  // Text Kop
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'PEMERINTAH PROVINSI JAWA TIMUR',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 14),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'DINAS PENDIDIKAN',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 14),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'SMK NEGERI 1 DRIYOREJO',
                          style: pw.TextStyle(font: pw.Font.timesBold(), fontSize: 16),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'Jalan Mirah Delima Kota Baru Driyorejo (KBD), Kabupaten Gresik, Jawa Timur 61177',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 9),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          'Telepon (031) 7580088',
                          style: pw.TextStyle(font: pw.Font.times(), fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              // Garis Kop (Double line: Thick then thin)
              pw.Container(
                width: double.infinity,
                child: pw.Column(
                  children: [
                    pw.Divider(thickness: 2.5, height: 2.5, color: PdfColors.black),
                    pw.Divider(thickness: 0.8, height: 1.5, color: PdfColors.black),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // HEADER
              pw.Center(
                child: pw.Text(
                  'LAPORAN BIMBINGAN KONSELING - BERDASARKAN JURUSAN',
                  style: pw.TextStyle(
                    color: PdfColors.black,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Center(
                child: pw.Text(
                  'Jurusan: $_filterJurusan | Tanggal Cetak: $formattedDate',
                  style: const pw.TextStyle(
                    color: PdfColors.black,
                    fontSize: 11,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),

              // TABLE
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  color: PdfColors.black,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                ),
                cellStyle: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.black,
                ),
                rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(), // Normal rows
                ),
                oddRowDecoration: const pw.BoxDecoration(
                  color: PdfColors.white, // No zebra striping for monochrome
                ),
                border: pw.TableBorder.all(color: PdfColors.black),
                cellPadding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerLeft,
                  4: pw.Alignment.centerLeft,
                  5: pw.Alignment.centerLeft,
                  6: pw.Alignment.centerLeft,
                  7: pw.Alignment.centerLeft,
                },
                columnWidths: {
                  0: const pw.FlexColumnWidth(0.5), // No
                  1: const pw.FlexColumnWidth(1.2), // Tanggal
                  2: const pw.FlexColumnWidth(1.5), // NIS
                  3: const pw.FlexColumnWidth(2),   // Nama
                  4: const pw.FlexColumnWidth(1.5), // Konselor
                  5: const pw.FlexColumnWidth(1.2), // Jenis
                  6: const pw.FlexColumnWidth(3),   // Isi
                  7: const pw.FlexColumnWidth(2),   // Tindakan
                },
                headers: ['No', 'Tanggal', 'NIS', 'Nama Siswa', 'Konselor', 'Jenis', 'Isi', 'Tindakan'],
                data: dataToExport.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  return [
                    '${i + 1}',
                    item['tanggal'] ?? '-',
                    item['nis'] ?? '-',
                    item['namaSiswa'] ?? '-',
                    item['namaKonselor'] ?? '-',
                    item['jenis'] ?? '-',
                    item['isi'] ?? '-',
                    item['tindakan'] ?? '-',
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 40),

              // SIGNATURE
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Tanda tangan',
                        style: pw.TextStyle(
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      pw.SizedBox(height: 60),
                      pw.Text(
                        dataToExport.isNotEmpty ? (dataToExport.first['namaKonselor'] ?? 'Admin') : 'Admin',
                        style: const pw.TextStyle(
                          color: PdfColors.black,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(width: 40),
                ],
              ),
            ];
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final jurusanClean = _filterJurusan.replaceAll(RegExp(r'\s+'), '_');
      final fileName = 'Laporan_Bimbingan_$jurusanClean.pdf';

      Directory? downloadDir;
      if (Platform.isAndroid) {
        downloadDir = Directory('/storage/emulated/0/Download');
        if (!await downloadDir.exists()) {
          downloadDir = await getExternalStorageDirectory();
        }
      } else {
        downloadDir = await getApplicationDocumentsDirectory();
      }

      if (downloadDir != null) {
        final filePath = '${downloadDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(pdfBytes);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Laporan berhasil disimpan di folder Download'),
                  ),
                ],
              ),
              backgroundColor: Color(0xFF10b981),
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('PDF generation error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuat PDF. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
