import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data';
import 'dart:io';
import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class LaporanPelanggaranScreen extends StatefulWidget {
  const LaporanPelanggaranScreen({super.key});

  @override
  State<LaporanPelanggaranScreen> createState() =>
      _LaporanPelanggaranScreenState();
}

class _LaporanPelanggaranScreenState extends State<LaporanPelanggaranScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _laporanData = [];
  bool _isLoading = true;
  String _searchTerm = '';
  DateTime? _filterStartDate;
  String _filterJenis = '';
  String _filterJurusan = '';
  List<String> _jenisOptions = [];
  List<String> _jurusanOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _fetchLaporanPelanggaran();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('authToken');
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateString);
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      return '$day-$month-$year';
    } catch (e) {
      return dateString;
    }
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  String _getSanksiFromTotal(int total) {
    if (total >= 100) return 'Drop Out';
    if (total >= 75) return 'Surat Peringatan 3';
    if (total >= 50) return 'Surat Peringatan 2';
    if (total >= 25) return 'Surat Peringatan 1';
    if (total > 0) return 'Peringatan Lisan';
    return '-';
  }

  Future<void> _fetchLaporanPelanggaran() async {
    try {
      setState(() => _isLoading = true);
      final token = await _getToken();

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          // Group data by siswa_id
          final Map<int, Map<String, dynamic>> groupedBySiswa = {};

          for (var item in result['data']) {
            final siswaId = item['siswa_id'] as int;
            if (!groupedBySiswa.containsKey(siswaId)) {
              groupedBySiswa[siswaId] = {
                'siswaId': siswaId,
                'nis': item['siswa']?['nis'] ?? '-',
                'namaSiswa': item['siswa']?['nama_siswa'] ?? '-',
                'jurusan': item['siswa']?['jurusan'] ?? '-',
                'pelanggaranList': <Map<String, dynamic>>[],
                'date': _formatDate(item['tanggal']),
                'originalDate': item['tanggal']?.toString().split('T')[0] ?? '',
                'suratPeringatan': item['surat_peringatan'],
                'suratUndangan': item['surat_undangan'],
                'updatedAt': item['updated_at'] ?? item['created_at'] ?? '',
              };
            } else {
              final itemTime = item['updated_at'] ?? item['created_at'] ?? '';
              final groupTime = groupedBySiswa[siswaId]!['updatedAt'] as String;
              if (itemTime.compareTo(groupTime) > 0) {
                groupedBySiswa[siswaId]!['updatedAt'] = itemTime;
              }
            }

            final point = item['pelanggaran']?['point'] ?? 0;
            final jumlah = item['jumlah_pelanggaran'] ?? 1;

            (groupedBySiswa[siswaId]!['pelanggaranList']
                    as List<Map<String, dynamic>>)
                .add({
                  'id': item['id_daftar_pelanggaran'],
                  'jenisPelanggaran':
                      item['pelanggaran']?['jenis_pelanggaran'] ?? '-',
                  'kodePelanggaran':
                      item['pelanggaran']?['kode_pelanggaran'] ?? '-',
                  'point': point,
                  'jumlahPelanggaran': jumlah,
                  'totalSkor': point * jumlah,
                  'tanggal': _formatDate(item['tanggal']),
                  'keterangan': item['keterangan'] ?? '-',
                });

            // Update surat peringatan if exists
            if (item['surat_peringatan'] != null &&
                item['surat_peringatan'].toString().isNotEmpty) {
              groupedBySiswa[siswaId]!['suratPeringatan'] =
                  item['surat_peringatan'];
            }
            
            // Update surat undangan if exists
            if (item['surat_undangan'] != null &&
                item['surat_undangan'].toString().isNotEmpty) {
              groupedBySiswa[siswaId]!['suratUndangan'] =
                  item['surat_undangan'];
            }
          }

          // Convert to list and calculate totals
          final transformedData =
              groupedBySiswa.values.map((group) {
                final pelanggaranList =
                    group['pelanggaranList'] as List<Map<String, dynamic>>;
                final totalSkorKumulatif = pelanggaranList.fold<int>(
                  0,
                  (sum, p) => sum + (p['totalSkor'] as int),
                );
                final jumlahJenisPelanggaran = pelanggaranList.length;

                return {
                  'siswaId': group['siswaId'],
                  'nis': group['nis'],
                  'namaSiswa': group['namaSiswa'],
                  'jurusan': group['jurusan'],
                  'pelanggaranList': pelanggaranList,
                  'jumlahPelanggaran': '$jumlahJenisPelanggaran jenis',
                  'totalSkor': totalSkorKumulatif,
                  'hukuman': _getSanksiFromTotal(totalSkorKumulatif),
                  'date': group['date'],
                  'originalDate': group['originalDate'],
                  'suratPeringatan': group['suratPeringatan'],
                  'suratUndangan': group['suratUndangan'],
                  'updatedAt': group['updatedAt'],
                };
              }).toList();

          // Sort by updatedAt descending (newest first)
          transformedData.sort((a, b) {
            final aTime = a['updatedAt']?.toString() ?? '';
            final bTime = b['updatedAt']?.toString() ?? '';
            if (aTime.isEmpty && bTime.isEmpty) {
              final aDate = a['originalDate']?.toString() ?? '';
              final bDate = b['originalDate']?.toString() ?? '';
              return bDate.compareTo(aDate);
            }
            return bTime.compareTo(aTime);
          });

          setState(() {
            _laporanData = transformedData;
            _extractJenisOptions();
            _extractJurusanOptions();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching laporan pelanggaran: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredData {
    return _laporanData.where((item) {
      // Search by NIS
      final matchesSearch =
          _searchTerm.isEmpty ||
          (item['nis']?.toString().toLowerCase().contains(
                _searchTerm.toLowerCase(),
              ) ??
              false);

      // Filter by date (exact date match)
      bool matchesDate = true;
      if (_filterStartDate != null) {
        final itemDateStr = item['originalDate'] as String;
        if (itemDateStr.isNotEmpty) {
          try {
            final itemDate = DateTime.parse(itemDateStr);
            final filterDate = DateTime(
              _filterStartDate!.year,
              _filterStartDate!.month,
              _filterStartDate!.day,
            );
            final itemDateOnly = DateTime(
              itemDate.year,
              itemDate.month,
              itemDate.day,
            );
            matchesDate = itemDateOnly.isAtSameMomentAs(filterDate);
          } catch (e) {
            matchesDate = true;
          }
        }
      }

      // Filter by jenis pelanggaran
      final matchesJenis =
          _filterJenis.isEmpty ||
          (item['pelanggaranList'] as List<Map<String, dynamic>>?)?.any(
                (p) => p['jenisPelanggaran'] == _filterJenis,
              ) ==
              true;

      // Filter by jurusan
      final matchesJurusan =
          _filterJurusan.isEmpty || item['jurusan'] == _filterJurusan;

      return matchesSearch && matchesDate && matchesJenis && matchesJurusan;
    }).toList();
  }

  int get _totalPages => (_filteredData.length / _itemsPerPage).ceil();

  List<Map<String, dynamic>> get _paginatedData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredData.length) return [];
    return _filteredData.sublist(
      startIndex,
      endIndex > _filteredData.length ? _filteredData.length : endIndex,
    );
  }

  /// Extract unique jenis values from pelanggaran data
  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _laporanData) {
      final pelanggaranList =
          item['pelanggaranList'] as List<Map<String, dynamic>>?;
      if (pelanggaranList != null) {
        for (var p in pelanggaranList) {
          final jenis = p['jenisPelanggaran']?.toString().trim() ?? '';
          if (jenis.isNotEmpty && jenis != '-') {
            uniqueJenis.add(jenis);
          }
        }
      }
    }
    _jenisOptions = uniqueJenis.toList()..sort();
  }

  /// Extract unique jurusan values from pelanggaran data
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
    _fetchLaporanPelanggaran();
  }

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

  void _showDetailModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailLaporanPelanggaranModal(data: data),
    );
  }

  void _showUploadModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => UploadSuratPeringatanModal(
            data: data,
            onUploadSuccess: () {
              _fetchLaporanPelanggaran();
            },
          ),
    );
  }

  void _showUploadUndanganModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => UploadSuratUndanganModal(
            data: data,
            onUploadSuccess: () {
              _fetchLaporanPelanggaran();
            },
          ),
    );
  }

  void _showExportModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExportLaporanPelanggaranModal(laporanData: data),
    );
  }

  void _showTemplateSPModal(Map<String, dynamic> data) {
    showDialog(
      context: context,
      barrierColor: const Color(0xFF035b71).withValues(alpha: 0.3),
      builder: (context) => TemplateSPModal(data: data),
    );
  }

  void _showTemplateUndanganModal(Map<String, dynamic> data) {
    showDialog(
      context: context,
      barrierColor: const Color(0xFF035b71).withValues(alpha: 0.3),
      builder: (context) => TemplateUndanganModal(data: data),
    );
  }

  Future<void> _openDocument(String? path, {String folder = 'surat-peringatan'}) async {
    if (path == null || path.isEmpty) return;

    // Check if path already contains /uploads/ prefix
    String docUrl;
    if (path.startsWith('/uploads/') || path.startsWith('uploads/')) {
      // Path already contains full path, just append to base URL
      final fullPath = path.startsWith('/') ? path : '/$path';
      docUrl = '${ApiConfig.baseUrl}$fullPath';
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      // Already a full URL - fix localhost for Android emulator
      docUrl = ApiConfig.fixUrl(path);
    } else {
      // Just filename, add the full path
      docUrl = '${ApiConfig.baseUrl}/uploads/$folder/$path';
    }

    try {
      final uri = Uri.parse(docUrl);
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

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Laporan Pelanggaran',
      child: Column(
        children: [
          // Statistics Cards
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Pelanggaran',
                    _laporanData.length,
                    Icons.warning_amber_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Data Terfilter',
                    _filteredData.length,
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
          if (!_isLoading && _filteredData.isNotEmpty) _buildPagination(),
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
                  'Tanggal',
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
            const Icon(
              Icons.calendar_today,
              color: AppColors.secondary,
              size: 18,
            ),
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
    if (_filteredData.isEmpty) {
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
      onRefresh: _fetchLaporanPelanggaran,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedData.length,
        itemBuilder:
            (context, index) => _buildLaporanCard(_paginatedData[index], index),
      ),
    );
  }

  Widget _buildLaporanCard(Map<String, dynamic> laporan, int index) {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final totalSkor = laporan['totalSkor'] as int;
    final hasSuratPeringatan =
        laporan['suratPeringatan'] != null &&
        laporan['suratPeringatan'].toString().isNotEmpty;
    final hasSuratUndangan =
        laporan['suratUndangan'] != null &&
        laporan['suratUndangan'].toString().isNotEmpty;

    // Color based on score
    Color skorColor;
    Color skorBgColor;
    if (totalSkor >= 100) {
      skorColor = const Color(0xFFdc2626);
      skorBgColor = const Color(0xFFfef2f2);
    } else if (totalSkor >= 50) {
      skorColor = const Color(0xFFd97706);
      skorBgColor = const Color(0xFFfef3c7);
    } else {
      skorColor = const Color(0xFF059669);
      skorBgColor = const Color(0xFFecfdf5);
    }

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
                // Header Row - No & NIS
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
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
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
                            laporan['namaSiswa'] ?? '-',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                'NIS: ${laporan['nis']}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                              if ((laporan['date'] ?? '').toString().isNotEmpty) ...[
                                Text(
                                  '  •  ',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  laporan['date'].toString(),
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Score Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: skorBgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$totalSkor',
                        style: TextStyle(
                          color: skorColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Info Row
                Row(
                  children: [
                    // Jurusan
                    Expanded(
                      child: _buildInfoItem(
                        Icons.school_outlined,
                        laporan['jurusan'] ?? '-',
                      ),
                    ),
                    // Jumlah Pelanggaran
                    Expanded(
                      child: _buildInfoItem(
                        Icons.list_alt_outlined,
                        laporan['jumlahPelanggaran'] ?? '-',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Sanksi Row
                Row(
                  children: [
                    Icon(
                      Icons.gavel_outlined,
                      size: 14,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Sanksi: ',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                    Expanded(
                      child: Text(
                        laporan['hukuman'] ?? '-',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Action Buttons & Badges
                Wrap(
                  spacing: 8,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    // Document Status Badges
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasSuratPeringatan)
                          GestureDetector(
                            onTap:
                                () => _openDocument(
                                  laporan['suratPeringatan']?.toString(),
                                  folder: 'surat-peringatan',
                                ),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF10b981),
                                    Color(0xFF34d399),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'SP Tersedia',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.open_in_new,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (!hasSuratUndangan) // Show "Belum ada SP" only if neither exists, to save visual noise
                          Text(
                            'Belum ada SP',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12,
                            ),
                          ),
                          
                        if (hasSuratUndangan)
                          GestureDetector(
                            onTap:
                                () => _openDocument(
                                  laporan['suratUndangan']?.toString(),
                                  folder: 'surat-undangan',
                                ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0284c7),
                                    Color(0xFF38bdf8),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.mail_outline,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Undangan Tersedia',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.open_in_new,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Action Icon Buttons Group
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        // Detail Button
                        GestureDetector(
                          onTap: () => _showDetailModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.secondary, AppColors.tertiary],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.visibility_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
    
                        // Template SP Button
                        GestureDetector(
                          onTap: () => _showTemplateSPModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF8b5cf6),
                                  Color(0xFFa78bfa),
                                ], // Purple gradient
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
    
                        // Template Undangan Button
                        GestureDetector(
                          onTap: () => _showTemplateUndanganModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF0284c7),
                                  Color(0xFF38bdf8),
                                ], // Blue gradient
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.mail_outline,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
    
                        // Upload Button
                        GestureDetector(
                          onTap: () => _showUploadModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFf59e0b), Color(0xFFfbbf24)],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.upload_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
    
                        // Upload Undangan Button
                        GestureDetector(
                          onTap: () => _showUploadUndanganModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF8b5cf6), Color(0xFFa855f7)], // Purple gradient
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.cloud_upload_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
    
                        // Export Button
                        GestureDetector(
                          onTap: () => _showExportModal(laporan),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.primary, AppColors.accent1],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.download_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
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

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.grey[700], fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPagination() {
    final startIndex = (_currentPage - 1) * _itemsPerPage + 1;
    final endIndex = (_currentPage * _itemsPerPage).clamp(
      0,
      _filteredData.length,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFf1f5f9), width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$startIndex - $endIndex dari ${_filteredData.length}',
            style: const TextStyle(color: Color(0xFF334155), fontSize: 12),
          ),
          Row(
            children: [
              _buildPageButton('Prev', _currentPage > 1, () {
                setState(() => _currentPage--);
              }),
              const SizedBox(width: 8),
              ...List.generate(_totalPages.clamp(0, 5), (index) {
                final pageNum = index + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _buildPageButton(
                    '$pageNum',
                    true,
                    () => setState(() => _currentPage = pageNum),
                    isActive: _currentPage == pageNum,
                  ),
                );
              }),
              const SizedBox(width: 8),
              _buildPageButton('Next', _currentPage < _totalPages, () {
                setState(() => _currentPage++);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPageButton(
    String text,
    bool enabled,
    VoidCallback onPressed, {
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient:
              isActive
                  ? const LinearGradient(
                    colors: [AppColors.secondary, AppColors.tertiary],
                  )
                  : null,
          color:
              isActive ? null : (enabled ? Colors.grey[200] : Colors.grey[100]),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            color:
                isActive
                    ? Colors.white
                    : (enabled ? Colors.grey[700] : Colors.grey[400]),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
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
      final dataToExport = _filteredData;
      final now = DateTime.now();
      final bulanIndonesia = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      final formattedDate =
          '${now.day} ${bulanIndonesia[now.month - 1]} ${now.year}';

      final ByteData logoData = await rootBundle.load('assets/images/kop_logo.jpg');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final logoImage = pw.MemoryImage(logoBytes);

      final pdf = pw.Document();

      // Build custom table rows manually to support multi-line cells
      final tableRows = <pw.TableRow>[];

      // Header row
      final headerTexts = [
        'No',
        'NIS',
        'Nama Siswa',
        'Jml Pelanggaran',
        'Total Skor',
        'Sanksi',
      ];
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children:
              headerTexts
                  .map(
                    (h) => pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 6,
                      ),
                      child: pw.Text(
                        h,
                        style: pw.TextStyle(
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
      );

      // Data rows
      for (int i = 0; i < dataToExport.length; i++) {
        final item = dataToExport[i];
        final pelanggaranList =
            item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

        // Build Jml Pelanggaran cell content with count + list
        final jmlText = item['jumlahPelanggaran'] ?? '-';
        final listPelanggaran = pelanggaranList
            .map((p) => '- ${p['jenisPelanggaran'] ?? '-'}')
            .join('\n');
        final jmlContent = '$jmlText\n\n$listPelanggaran';

        final bgColor = PdfColors.white;

        tableRows.add(
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: bgColor,
              border: pw.Border.all(color: PdfColors.black),
            ),
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  '${i + 1}',
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  item['nis'] ?? '-',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  item['namaSiswa'] ?? '-',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  jmlContent,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  '${item['totalSkor'] ?? 0}',
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                child: pw.Text(
                  item['hukuman'] ?? '-',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        );
      }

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
                  'LAPORAN PELANGGARAN SISWA - BERDASARKAN JURUSAN',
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
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.black),
                columnWidths: {
                  0: const pw.FlexColumnWidth(0.5), // No
                  1: const pw.FlexColumnWidth(1.5), // NIS
                  2: const pw.FlexColumnWidth(2), // Nama Siswa
                  3: const pw.FlexColumnWidth(2.5), // Jml Pelanggaran
                  4: const pw.FlexColumnWidth(1.2), // Total Skor
                  5: const pw.FlexColumnWidth(2), // Sanksi
                },
                children: tableRows,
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
                        dataToExport.isNotEmpty
                            ? (dataToExport.first['namaKonselor'] ?? 'Guru BK')
                            : 'Guru BK',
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
      final fileName = 'Laporan_Pelanggaran_$jurusanClean.pdf';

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
