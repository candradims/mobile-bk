import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../utils/api_config.dart';
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';
import '../admin/LaporanPelanggaran/widgets/index.dart'; // Reuse the modal from admin

class LaporanPelanggaranWalikelasScreen extends StatefulWidget {
  const LaporanPelanggaranWalikelasScreen({super.key});

  @override
  State<LaporanPelanggaranWalikelasScreen> createState() => _LaporanPelanggaranWalikelasScreenState();
}

class _LaporanPelanggaranWalikelasScreenState extends State<LaporanPelanggaranWalikelasScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _laporanData = [];
  bool _isLoading = true;
  String _searchTerm = '';
  String _filterJenis = '';
  List<String> _jenisOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  
  Map<String, dynamic> _waliInfo = {'nama': '-', 'jurusan': '-'};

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



  Future<void> _fetchLaporanPelanggaran() async {
    try {
      setState(() => _isLoading = true);
      
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);

      final String jurusanWali = userData['jurusan'] ?? '-';
      final String namaWali = userData['nama'] ?? '-';

      setState(() {
        _waliInfo = {'nama': namaWali, 'jurusan': jurusanWali};
      });

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/summary'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          final dataList = result['data'] as List;
          
          final transformedData = dataList
              .map((item) {
                // Ensure date formatting is consistent
                final originalDate = item['last_updated']?.toString().split('T')[0] ?? '';
                final displayDate = _formatDate(item['last_updated']);
                
                final pelanggaranList = (item['pelanggaranList'] as List?)?.map((p) => {
                  'id': p['id'],
                  'jenisPelanggaran': p['jenis'] ?? p['jenisPelanggaran'] ?? '-',
                  'kodePelanggaran': p['kodePelanggaran'] ?? '-',
                  'point': p['point'] ?? 0,
                  'jumlahPelanggaran': p['jumlah'] ?? p['jumlahPelanggaran'] ?? 1,
                  'totalSkor': p['totalSkor'] ?? 0,
                  'tanggal': _formatDate(p['tanggal']),
                  'keterangan': p['keterangan'] ?? '-',
                }).toList() ?? [];
                
                return {
                  'siswaId': item['siswaId'],
                  'nis': item['nis'] ?? '-',
                  'namaSiswa': item['namaSiswa'] ?? '-',
                  'jurusan': item['jurusan'] ?? '-',
                  'pelanggaranList': pelanggaranList,
                  'jumlahPelanggaran': '${pelanggaranList.length} jenis',
                  'totalSkor': item['totalSkor'] ?? 0,
                  'hukuman': item['hukuman'] ?? '-',
                  'date': displayDate,
                  'originalDate': originalDate,
                  'suratPeringatan': item['suratPeringatan'],
                  'suratUndangan': item['suratUndangan'],
                  'updatedAt': item['last_updated'] ?? '',
                };
              })
              .where((item) => item['jurusan'] == jurusanWali)
              .toList();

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
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching laporan pelanggaran: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<Map<String, dynamic>> get _filteredData {
    return _laporanData.where((item) {
      final matchesSearch = _searchTerm.isEmpty || (item['nis']?.toString().toLowerCase().contains(_searchTerm.toLowerCase()) ?? false) || (item['namaSiswa']?.toString().toLowerCase().contains(_searchTerm.toLowerCase()) ?? false);

      final matchesJenis = _filterJenis.isEmpty || (item['pelanggaranList'] as List<Map<String, dynamic>>?)?.any((p) => p['jenisPelanggaran'] == _filterJenis) == true;

      return matchesSearch && matchesJenis;
    }).toList();
  }

  int get _totalPages => (_filteredData.length / _itemsPerPage).ceil().clamp(1, 999);

  List<Map<String, dynamic>> get _paginatedData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredData.length) return [];
    return _filteredData.sublist(
      startIndex,
      endIndex > _filteredData.length ? _filteredData.length : endIndex,
    );
  }

  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _laporanData) {
      final pelanggaranList = item['pelanggaranList'] as List<Map<String, dynamic>>?;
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

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterJenis = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchLaporanPelanggaran();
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

  void _showDetailModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailLaporanPelanggaranModal(data: data),
    );
  }

  Future<void> _openDocument(String? path, {String folder = 'surat-peringatan'}) async {
    if (path == null || path.isEmpty) return;

    String docUrl;
    if (path.startsWith('/uploads/') || path.startsWith('uploads/')) {
      final fullPath = path.startsWith('/') ? path : '/$path';
      docUrl = '${ApiConfig.baseUrl}$fullPath';
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      docUrl = ApiConfig.fixUrl(path);
    } else {
      docUrl = '${ApiConfig.baseUrl}/uploads/$folder/$path';
    }

    try {
      final uri = Uri.parse(docUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening document: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka dokumen'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Riwayat Pelanggaran',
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
                  BoxShadow(color: AppColors.secondary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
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
                          'Catatan Pelanggaran — Jurusan ${_waliInfo['jurusan']}',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const Text(
                          'Menampilkan data pelanggaran siswa dari jurusan yang Anda tangani',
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
                  child: _buildStatCard('Total Pelanggaran', _laporanData.length, Icons.warning_amber_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard('Data Terfilter', _filteredData.length, Icons.filter_list),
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
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: AppColors.secondary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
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
                Text('$count', style: const TextStyle(color: AppColors.primary, fontSize: 24, fontWeight: FontWeight.w700)),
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
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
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

          // Filter Row
          Row(
            children: [
              Expanded(child: _buildJenisFilterDropdown()),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _handleRefresh,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: AppColors.secondary.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 2)),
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
    if (_filteredData.isEmpty) {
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
            Text('Tidak ada data', style: TextStyle(color: Colors.grey[700], fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Data laporan tidak ditemukan', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchLaporanPelanggaran,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _paginatedData.length,
        itemBuilder: (context, index) {
          final item = _paginatedData[index];
          final startIndex = (_currentPage - 1) * _itemsPerPage;
          return _buildPelanggaranCard(item, startIndex + index + 1);
        },
      ),
    );
  }

  Widget _buildPelanggaranCard(Map<String, dynamic> item, int number) {
    final totalSkor = item['totalSkor'] as int? ?? 0;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with number and detail button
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
                Text(
                  '#$number',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontSize: 16,
                  ),
                ),
                // Detail button with eye icon
                GestureDetector(
                  onTap: () => _showDetailModal(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.visibility, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Detail',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
                // Two columns: NIS/JURUSAN | NAMA SISWA/JUMLAH PELANGGARAN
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
                          _buildLabelWithChip(
                            'JUMLAH PELANGGARAN',
                            item['jumlahPelanggaran'] ?? '-',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Two stat boxes: TOTAL SKOR | HUKUMAN
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _getSkorBackgroundColor(totalSkor),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'TOTAL SKOR',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$totalSkor',
                              style: TextStyle(
                                fontSize: 28,
                                color: _getSkorTextColor(totalSkor),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFfdf4ff),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Sanksi',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item['hukuman'] ?? '-',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFFa855f7),
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Document Buttons if exist
                if ((item['suratPeringatan'] != null && item['suratPeringatan'].toString().isNotEmpty) || 
                    (item['suratUndangan'] != null && item['suratUndangan'].toString().isNotEmpty)) ...[
                  const SizedBox(height: 16),
                  Divider(color: Colors.grey[200], height: 1),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (item['suratPeringatan'] != null && item['suratPeringatan'].toString().isNotEmpty)
                        _buildDocumentButton('Surat Peringatan', () => _openDocument(item['suratPeringatan'], folder: 'surat-peringatan')),
                      if (item['suratUndangan'] != null && item['suratUndangan'].toString().isNotEmpty)
                        _buildDocumentButton('Surat Undangan', () => _openDocument(item['suratUndangan'], folder: 'surat-undangan')),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getSkorBackgroundColor(int skor) {
    if (skor >= 100) return const Color(0xFFfef2f2);
    if (skor >= 50) return const Color(0xFFfef3c7);
    return const Color(0xFFecfdf5);
  }

  Color _getSkorTextColor(int skor) {
    if (skor >= 100) return const Color(0xFFdc2626);
    if (skor >= 50) return const Color(0xFFd97706);
    return const Color(0xFF059669);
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
    );
  }

  Widget _buildLabelWithChip(String label, String chipText) {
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
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            chipText,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF3b82f6), Color(0xFF60a5fa)]),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: const Color(0xFF3b82f6).withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.description, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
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
