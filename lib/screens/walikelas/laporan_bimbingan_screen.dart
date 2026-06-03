import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';
import '../admin/LaporanBimbingan/widgets/index.dart'; // Reuse the modal from admin

class LaporanBimbinganWalikelasScreen extends StatefulWidget {
  const LaporanBimbinganWalikelasScreen({super.key});

  @override
  State<LaporanBimbinganWalikelasScreen> createState() => _LaporanBimbinganWalikelasScreenState();
}

class _LaporanBimbinganWalikelasScreenState extends State<LaporanBimbinganWalikelasScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  DateTime? _filterStartDate;
  String _filterJenis = '';
  List<String> _jenisOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  Map<String, dynamic> _waliInfo = {'nama': '-', 'jurusan': '-'};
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
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);

      final String jurusanWali = userData['jurusan'] ?? '-';
      final String namaWali = userData['nama'] ?? '-';

      setState(() {
        _waliInfo = {'nama': namaWali, 'jurusan': jurusanWali};
      });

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
          final transformedData = (result['data'] as List)
              .map(
                (item) => {
                  'id': item['id_bimbingan'],
                  'tanggal': _formatDate(item['tanggal']),
                  'originalTanggal': item['tanggal'] != null ? item['tanggal'].toString().split('T')[0] : '',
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
              // Hanya ambil data yang jurusannya sama dengan wali kelas
              .where((item) => item['jurusan'] == jurusanWali)
              .toList()
            ..sort((a, b) {
              final dateA = DateTime.tryParse(a['_sortDate'] ?? '') ?? DateTime(2000);
              final dateB = DateTime.tryParse(b['_sortDate'] ?? '') ?? DateTime(2000);
              return dateB.compareTo(dateA); // DESC: terbaru di atas
            });

          setState(() {
            _laporanData = List<Map<String, dynamic>>.from(transformedData);
            _extractJenisOptions();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching laporan data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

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

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterStartDate = null;
      _filterJenis = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchLaporanData();
  }

  List<Map<String, dynamic>> get _filteredLaporan {
    return _laporanData.where((item) {
      final matchesSearch = _searchTerm.isEmpty || item['nis'].toLowerCase().contains(_searchTerm.toLowerCase()) || item['namaSiswa'].toLowerCase().contains(_searchTerm.toLowerCase());

      bool matchesDate = true;
      if (_filterStartDate != null) {
        final itemDateStr = item['originalTanggal'] as String;
        if (itemDateStr.isNotEmpty) {
          try {
            final itemDate = DateTime.parse(itemDateStr);
            final filterDate = DateTime(_filterStartDate!.year, _filterStartDate!.month, _filterStartDate!.day);
            final itemDateOnly = DateTime(itemDate.year, itemDate.month, itemDate.day);
            matchesDate = itemDateOnly.isAtSameMomentAs(filterDate);
          } catch (e) {
            matchesDate = true;
          }
        }
      }

      final matchesJenis = _filterJenis.isEmpty || item['jenis'] == _filterJenis;

      return matchesSearch && matchesDate && matchesJenis;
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

  int get _totalPages => (_filteredLaporan.length / _itemsPerPage).ceil().clamp(1, 999);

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
          hint: Text('Semua Jenis', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
          items: [
            const DropdownMenuItem(value: '', child: Text('Semua Jenis', style: TextStyle(fontSize: 13))),
            ..._jenisOptions.map(
              (jenis) => DropdownMenuItem(
                value: jenis,
                child: Text(jenis, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) => setState(() {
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
      pageTitle: 'Riwayat Bimbingan',
      child: Column(
        children: [
          // Banner Jurusan
          if (_waliInfo['jurusan'] != '-')
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.secondary, AppColors.tertiary],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.secondary.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat Bimbingan — Jurusan ${_waliInfo['jurusan']}',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const Text(
                          'Menampilkan data bimbingan siswa dari jurusan yang Anda tangani',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Statistics Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard('Total Bimbingan', _laporanData.length, Icons.assignment_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard('Data Terfilter', _filteredLaporan.length, Icons.filter_list),
                ),
              ],
            ),
          ),

          // Search & Filter
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildSearchFilterSection(),
          ),

          // Table/List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.secondary))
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
                  style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count',
                  style: const TextStyle(color: AppColors.primary, fontSize: 24, fontWeight: FontWeight.w700),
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
            onChanged: (value) => setState(() {
              _searchTerm = value;
              _currentPage = 1;
            }),
            decoration: InputDecoration(
              hintText: 'Cari NIS atau Nama Siswa...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
              suffixIcon: _searchTerm.isNotEmpty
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 12),

          // Date Filter Row
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectStartDate(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFf8fafc),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFe2e8f0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: AppColors.secondary, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _filterStartDate != null ? _formatDisplayDate(_filterStartDate!) : 'Tanggal',
                            style: TextStyle(
                              color: _filterStartDate != null ? AppColors.primary : Colors.grey[400],
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_filterStartDate != null)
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
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _buildJenisFilterDropdown()),
              const SizedBox(width: 8),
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
                  child: const Icon(Icons.refresh, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ],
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
                gradient: LinearGradient(colors: [Colors.grey[200]!, Colors.grey[300]!]),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off, size: 48, color: Colors.grey[500]),
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada data',
              style: TextStyle(color: Colors.grey[700], fontSize: 18, fontWeight: FontWeight.w600),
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
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _paginatedLaporan.length,
        itemBuilder: (context, index) {
          final item = _paginatedLaporan[index];
          final startIndex = (_currentPage - 1) * _itemsPerPage;
          return _buildLaporanCard(item, startIndex + index + 1);
        },
      ),
    );
  }

  Widget _buildLaporanCard(Map<String, dynamic> item, int number) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFe2e8f0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showDetailModal(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.secondary, width: 4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          '#$number',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          item['tanggal'] ?? '',
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        item['jenis'] ?? '-',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: Colors.grey[200]),

              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Two columns: NIS/JURUSAN | NAMA SISWA/KONSELOR
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabelValue('NIS', item['nis'] ?? '-'),
                              const SizedBox(height: 12),
                              _buildLabelValue(
                                'JURUSAN',
                                item['jurusan'] ?? '-',
                                valueColor: AppColors.secondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabelValue(
                                'NAMA SISWA',
                                item['namaSiswa'] ?? '-',
                              ),
                              const SizedBox(height: 12),
                              _buildLabelValue(
                                'KONSELOR',
                                item['namaKonselor'] ?? '-',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Divider(height: 1, color: Colors.grey[200]),
                    const SizedBox(height: 16),

                    // ISI KONSELING
                    _buildLabelValue('ISI KONSELING', ''),
                    const SizedBox(height: 4),
                    Text(
                      item['isi'] ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        height: 1.4,
                      ),
                    ),

                    // TINDAKAN
                    if ((item['tindakan'] ?? '').toString().isNotEmpty &&
                        item['tindakan'] != '-') ...[
                      const SizedBox(height: 16),
                      _buildLabelValue('TINDAKAN', ''),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: const Border(
                            left: BorderSide(color: AppColors.secondary, width: 3),
                          ),
                        ),
                        child: Text(
                          item['tindakan'] ?? '-',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabelValue(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[500],
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        if (value.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: valueColor ?? const Color(0xFF1e293b),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPagination() {
    final startIndex = (_currentPage - 1) * _itemsPerPage + 1;
    final endIndex = (_currentPage * _itemsPerPage).clamp(
      0,
      _filteredLaporan.length,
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
            '$startIndex - $endIndex dari ${_filteredLaporan.length}',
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
              isActive || (enabled && text != 'Prev' && text != 'Next')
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
}
