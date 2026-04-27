import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class HistoriPelanggaranSiswaScreen extends StatefulWidget {
  const HistoriPelanggaranSiswaScreen({super.key});

  @override
  State<HistoriPelanggaranSiswaScreen> createState() =>
      _HistoriPelanggaranSiswaScreenState();
}

class _HistoriPelanggaranSiswaScreenState
    extends State<HistoriPelanggaranSiswaScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  DateTime? _filterStart;
  String _filterJenis = '';
  List<String> _jenisOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _historiData = [];
  Map<String, dynamic>? _selectedItem;

  @override
  void initState() {
    super.initState();
    _fetchData();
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

  String _getSanksi(int totalSkor) {
    if (totalSkor >= 100) return 'Drop Out';
    if (totalSkor >= 75) return 'Surat Peringatan 3';
    if (totalSkor >= 50) return 'Surat Peringatan 2';
    if (totalSkor >= 25) return 'Surat Peringatan 1';
    if (totalSkor > 0) return 'Peringatan Lisan';
    return '-';
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);
      final penggunaId = userData['id_pengguna'];

      if (penggunaId == null) {
        debugPrint('User ID tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Get siswa data by pengguna_id
      final siswaRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/pengguna/$penggunaId'),
        headers: headers,
      );

      if (siswaRes.statusCode != 200) {
        throw Exception('Gagal mengambil data siswa');
      }

      final siswaResult = json.decode(siswaRes.body);
      final siswaData = siswaResult['data'];

      if (siswaData == null) {
        debugPrint('Siswa data tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      final siswaId = siswaData['id_siswa'];

      // Fetch pelanggaran
      final pelanggaranRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/siswa/$siswaId'),
        headers: headers,
      );

      if (pelanggaranRes.statusCode != 200) {
        throw Exception('Gagal mengambil data pelanggaran');
      }

      final pelanggaranResult = json.decode(pelanggaranRes.body);
      final dataList = pelanggaranResult['data'] as List<dynamic>? ?? [];

      // Build pelanggaran list from all records
      List<Map<String, dynamic>> pelanggaranList =
          dataList.map((item) {
            final point = item['pelanggaran']?['point'] ?? 0;
            final jumlah = item['jumlah_pelanggaran'] ?? 1;
            return {
              'id': item['id_daftar_pelanggaran'],
              'jenisPelanggaran':
                  item['pelanggaran']?['jenis_pelanggaran'] ?? '-',
              'point': point,
              'jumlahPelanggaran': jumlah,
              'totalSkor': point * jumlah,
              'tanggal': item['tanggal'],
              'tanggalFormatted': _formatDate(item['tanggal']),
              'keterangan': item['keterangan'] ?? '-',
            };
          }).toList();

      // Calculate cumulative totals
      int totalSkorKumulatif = 0;
      for (var p in pelanggaranList) {
        totalSkorKumulatif += (p['totalSkor'] as int);
      }

      // Determine sanksi
      String sanksi = _getSanksi(totalSkorKumulatif);

      // Create single grouped record for this siswa
      if (pelanggaranList.isNotEmpty) {
        final groupedData = {
          'id': siswaId,
          'siswaId': siswaId,
          'nis': siswaData['nis'] ?? '',
          'namaSiswa': siswaData['nama_siswa'] ?? '',
          'jurusan': siswaData['jurusan'] ?? '-',
          'pelanggaranList': pelanggaranList,
          'jumlahPelanggaran': '${pelanggaranList.length} jenis',
          'totalSkor': totalSkorKumulatif,
          'hukuman': sanksi,
        };

        setState(() {
          _historiData = [groupedData];
          _extractJenisOptions();
        });
      } else {
        setState(() {
          _historiData = [];
        });
      }
    } catch (e) {
      debugPrint('Error fetching data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Extract unique jenis values from pelanggaran data
  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _historiData) {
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

  void _handleRefresh() {
    setState(() {
      _searchController.clear();
      _searchTerm = '';
      _filterStart = null;
      _filterJenis = '';
      _currentPage = 1;
    });
    _fetchData();
  }

  void _showDetailModal(Map<String, dynamic> item) {
    setState(() => _selectedItem = item);
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _buildDetailModal(),
    );
  }

  List<Map<String, dynamic>> get _filteredData {
    return _historiData.where((item) {
      final pelanggaranList =
          item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

      final matchesSearch =
          _searchTerm.isEmpty ||
          pelanggaranList.any(
            (p) => p['jenisPelanggaran'].toString().toLowerCase().contains(
              _searchTerm.toLowerCase(),
            ),
          );

      bool matchesStart = true;
      if (_filterStart != null) {
        matchesStart = pelanggaranList.any((p) {
          final tanggal = p['tanggal']?.toString();
          if (tanggal == null) return false;
          final itemDate = DateTime.tryParse(tanggal);
          if (itemDate == null) return false;
          return itemDate.isAfter(_filterStart!) ||
              itemDate.isAtSameMomentAs(_filterStart!);
        });
      }

      // Filter by jenis
      final matchesJenis =
          _filterJenis.isEmpty ||
          pelanggaranList.any((p) => p['jenisPelanggaran'] == _filterJenis);

      return matchesSearch && matchesStart && matchesJenis;
    }).toList();
  }

  int get _totalPages =>
      (_filteredData.length / _itemsPerPage)
          .ceil()
          .clamp(1, double.infinity)
          .toInt();

  List<Map<String, dynamic>> get _currentPageData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    return _filteredData.skip(startIndex).take(_itemsPerPage).toList();
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterStart ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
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
        _filterStart = picked;
        _currentPage = 1;
      });
    }
  }

  Widget _buildJenisDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color:
            _filterJenis.isNotEmpty
                ? AppColors.secondary.withValues(alpha: 0.1)
                : const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              _filterJenis.isNotEmpty
                  ? AppColors.secondary
                  : const Color(0xFFe2e8f0),
          width: 2,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _filterJenis.isEmpty ? null : _filterJenis,
          hint: Text(
            'Semua Jenis',
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
          ),
          icon: Icon(
            Icons.keyboard_arrow_down,
            color:
                _filterJenis.isNotEmpty
                    ? AppColors.secondary
                    : Colors.grey[400],
            size: 20,
          ),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Semua Jenis', style: TextStyle(fontSize: 12)),
            ),
            ..._jenisOptions.map(
              (jenis) => DropdownMenuItem(
                value: jenis,
                child: Text(
                  jenis,
                  style: const TextStyle(fontSize: 12),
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

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Histori Pelanggaran',
      child: Column(
        children: [
          // Statistics Cards
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildStatisticsCards(),
          ),

          // Search & Filter Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSearchFilterSection(),
          ),

          // Content List
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                      ),
                    )
                    : _buildContentList(),
          ),

          // Pagination
          if (!_isLoading && _filteredData.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.warning_amber_rounded,
            label: 'Total Pelanggaran',
            value: '${_historiData.length}',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.filter_list,
            label: 'Data Terfilter',
            value: '${_filteredData.length}',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFf1f5f9), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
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
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  value,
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
          // Search field
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchTerm = value;
                _currentPage = 1;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari Jenis Pelanggaran...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
              filled: true,
              fillColor: const Color(0xFFf8fafc),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFe2e8f0),
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFe2e8f0),
                  width: 2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.secondary,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Date filters and refresh button
          Row(
            children: [
              Expanded(
                child: _buildDateButton(
                  onTap: () => _selectDate(context, true),
                  text:
                      _filterStart != null
                          ? '${_filterStart!.day}/${_filterStart!.month}/${_filterStart!.year}'
                          : 'Dari Tanggal',
                  hasValue: _filterStart != null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _buildJenisDropdown()),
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
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateButton({
    required VoidCallback onTap,
    required String text,
    required bool hasValue,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color:
              hasValue
                  ? AppColors.secondary.withValues(alpha: 0.1)
                  : const Color(0xFFf8fafc),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasValue ? AppColors.secondary : const Color(0xFFe2e8f0),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 16,
              color: hasValue ? AppColors.secondary : Colors.grey[400],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: hasValue ? AppColors.secondary : Colors.grey[500],
                  fontSize: 12,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentList() {
    if (_currentPageData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey[200]!, Colors.grey[300]!],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 40,
                color: Colors.grey[500],
              ),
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
              'Data histori pelanggaran tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _currentPageData.length,
      itemBuilder: (context, index) {
        final item = _currentPageData[index];
        final startIndex = (_currentPage - 1) * _itemsPerPage;
        return _buildPelanggaranCard(item, startIndex + index + 1);
      },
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

  Widget _buildDetailModal() {
    if (_selectedItem == null) return const SizedBox.shrink();

    final pelanggaranList =
        _selectedItem!['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
    final totalSkor = _selectedItem!['totalSkor'] as int? ?? 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 550, maxHeight: 600),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.accent1],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Detail Histori Pelanggaran',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_selectedItem!['namaSiswa'] ?? '-'} - ${_selectedItem!['nis'] ?? '-'}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 3 Stat cards row
                    Row(
                      children: [
                        Expanded(
                          child: _buildModalStatCard(
                            'Jumlah Pelanggaran',
                            '${pelanggaranList.length}',
                            const Color(0xFFe0f2fe),
                            const Color(0xFF0369a1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildModalStatCard(
                            'Total Skor',
                            '$totalSkor',
                            _getSkorBackgroundColor(totalSkor),
                            _getSkorTextColor(totalSkor),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFf3e8ff),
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
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedItem!['hukuman'] ?? '-',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF7c3aed),
                                    fontWeight: FontWeight.w700,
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

                    const SizedBox(height: 20),

                    // Table header
                    const Text(
                      'Daftar Pelanggaran',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1e293b),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Table
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFe2e8f0),
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          // Table header row
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(11),
                              ),
                            ),
                            child: const Row(
                              children: [
                                _TableHeaderCell('No', flex: 1),
                                _TableHeaderCell('Tanggal', flex: 2),
                                _TableHeaderCell('Jenis', flex: 3),
                                _TableHeaderCell('Point', flex: 1),
                                _TableHeaderCell('Jml', flex: 1),
                                _TableHeaderCell('Skor', flex: 1),
                              ],
                            ),
                          ),
                          // Table data rows
                          ...pelanggaranList.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final p = entry.value;
                            final isEven = idx % 2 == 0;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isEven
                                        ? Colors.white
                                        : const Color(0xFFf8fafc),
                                border: Border(
                                  bottom: BorderSide(
                                    color:
                                        idx == pelanggaranList.length - 1
                                            ? Colors.transparent
                                            : const Color(0xFFe2e8f0),
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _TableDataCell('${idx + 1}', flex: 1),
                                  _TableDataCell(
                                    p['tanggalFormatted'] ?? '-',
                                    flex: 2,
                                  ),
                                  _TableDataCell(
                                    p['jenisPelanggaran'] ?? '-',
                                    flex: 3,
                                  ),
                                  Expanded(
                                    flex: 1,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10b981),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          '${p['point']}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  _TableDataCell(
                                    '${p['jumlahPelanggaran']}',
                                    flex: 1,
                                  ),
                                  _TableDataCell(
                                    '${p['totalSkor']}',
                                    flex: 1,
                                    isBold: true,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModalStatCard(
    String label,
    String value,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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

class _TableHeaderCell extends StatelessWidget {
  final String text;
  final int flex;

  const _TableHeaderCell(this.text, {this.flex = 1});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _TableDataCell extends StatelessWidget {
  final String text;
  final int flex;
  final bool isBold;

  const _TableDataCell(this.text, {this.flex = 1, this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: isBold ? AppColors.primary : const Color(0xFF334155),
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
