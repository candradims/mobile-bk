import 'dart:io';
import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class HistoriPelanggaranScreen extends StatefulWidget {
  const HistoriPelanggaranScreen({super.key});

  @override
  State<HistoriPelanggaranScreen> createState() =>
      _HistoriPelanggaranScreenState();
}

class _HistoriPelanggaranScreenState extends State<HistoriPelanggaranScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  DateTime? _filterStart;
  String _filterJenis = '';
  List<String> _jenisOptions = [];
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _historiData = [];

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
    if (dateString == null || dateString.isEmpty) return '';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
    } catch (e) {
      return '';
    }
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

      // Get orang tua info berdasarkan pengguna_id
      final orangTuaRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua/pengguna/$penggunaId'),
        headers: headers,
      );

      if (orangTuaRes.statusCode != 200) {
        throw Exception('Gagal mengambil data orang tua');
      }

      final orangTuaData = json.decode(orangTuaRes.body);
      final siswaId = orangTuaData['data']?['siswa_id'];
      final siswaInfo = orangTuaData['data']?['siswa'];

      if (siswaId == null) {
        debugPrint('Siswa ID tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      // Fetch daftar pelanggaran berdasarkan siswa_id
      final pelanggaranRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/siswa/$siswaId'),
        headers: headers,
      );

      if (pelanggaranRes.statusCode != 200) {
        throw Exception('Gagal mengambil data pelanggaran');
      }

      final pelanggaranData = json.decode(pelanggaranRes.body);

      // Transform data untuk tampilan
      final List<dynamic> dataList = pelanggaranData['data'] ?? [];

      // Capture surat_peringatan and surat_undangan from any record that has it
      String? latestSuratPeringatan;
      String? latestSuratUndangan;

      // Group by tanggal dan status
      Map<String, Map<String, dynamic>> groupedData = {};

      for (var item in dataList) {
        final siswa = item['siswa'] ?? {};
        final pelanggaran = item['pelanggaran'] ?? {};
        final tanggal = item['tanggal']?.toString().split('T')[0] ?? '';
        final status = item['status'] ?? 'proses';
        final key = '$tanggal-$status';

        // Capture surat_peringatan and surat_undangan if available
        if (item['surat_peringatan'] != null &&
            item['surat_peringatan'].toString().isNotEmpty) {
          latestSuratPeringatan = item['surat_peringatan'].toString();
        }
        if (item['surat_undangan'] != null &&
            item['surat_undangan'].toString().isNotEmpty) {
          latestSuratUndangan = item['surat_undangan'].toString();
        }

        if (!groupedData.containsKey(key)) {
          groupedData[key] = {
            'tanggal': tanggal,
            'date': _formatDate(item['tanggal']),
            'originalDate': tanggal,
            'nis': siswa['nis'] ?? siswaInfo?['nis'] ?? '',
            'namaSiswa': siswa['nama_siswa'] ?? siswaInfo?['nama_siswa'] ?? '',
            'jurusan': siswa['jurusan'] ?? siswaInfo?['jurusan'] ?? '-',
            'status': status,
            'pelanggaranList': <Map<String, dynamic>>[],
            'totalPoin': 0,
          };
        }

        final jumlahPelanggaran = item['jumlah_pelanggaran'] ?? 1;
        final totalSkor = item['total_skor'] ?? 0;

        final pelanggaranItem = {
          'id': item['id_daftar_pelanggaran'],
          'jenisPelanggaran': pelanggaran['jenis_pelanggaran'] ?? '-',
          'deskripsi': item['keterangan'] ?? pelanggaran['hukuman'] ?? '-',
          'poin': totalSkor,
          'jumlah': jumlahPelanggaran,
          'sanksiDiberikan': item['hukuman_diberikan'] ?? '-',
        };

        (groupedData[key]!['pelanggaranList'] as List<Map<String, dynamic>>)
            .add(pelanggaranItem);
        groupedData[key]!['totalPoin'] =
            (groupedData[key]!['totalPoin'] as int) + (totalSkor as int);
      }

      // Attach suratPeringatan and suratUndangan to all grouped records
      if (latestSuratPeringatan != null) {
        for (var key in groupedData.keys) {
          groupedData[key]!['suratPeringatan'] = latestSuratPeringatan;
        }
      }
      if (latestSuratUndangan != null) {
        for (var key in groupedData.keys) {
          groupedData[key]!['suratUndangan'] = latestSuratUndangan;
        }
      }

      setState(() {
        _historiData = groupedData.values.toList();
        // Sort by date descending
        _historiData.sort(
          (a, b) => (b['originalDate'] ?? '').toString().compareTo(
            (a['originalDate'] ?? '').toString(),
          ),
        );
        _extractJenisOptions();
      });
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

  List<Map<String, dynamic>> get _filteredData {
    return _historiData.where((item) {
      final pelanggaranList =
          item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
      final matchesSearch =
          _searchTerm.isEmpty ||
          pelanggaranList.any(
            (p) =>
                (p['jenisPelanggaran']?.toString().toLowerCase().contains(
                      _searchTerm.toLowerCase(),
                    ) ??
                    false) ||
                (p['deskripsi']?.toString().toLowerCase().contains(
                      _searchTerm.toLowerCase(),
                    ) ??
                    false),
          );

      bool matchesStart = true;
      if (_filterStart != null && item['originalDate'] != null) {
        final itemDate = DateTime.tryParse(item['originalDate']);
        if (itemDate != null) {
          matchesStart =
              itemDate.isAfter(_filterStart!) ||
              itemDate.isAtSameMomentAs(_filterStart!);
        }
      }

      // Filter by jenis pelanggaran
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

  int get _totalPelanggaran {
    int count = 0;
    for (var item in _historiData) {
      final list = item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
      count += list.length;
    }
    return count;
  }

  void _showDetailModal(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildDetailModal(item),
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
            value: '$_totalPelanggaran',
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
              hintText: 'Cari jenis pelanggaran...',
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
              child: Icon(Icons.search_off, size: 40, color: Colors.grey[500]),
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
              'Data histori pelanggaran anak tidak ditemukan',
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
    final totalSkor = item['totalPoin'] ?? 0;
    final pelanggaranList =
        item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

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
                            '${pelanggaranList.length} jenis',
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
                              _getSanksi(totalSkor),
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

                const SizedBox(height: 16),

                // Surat Peringatan Section
                _buildSuratPeringatanSection(item),
                const SizedBox(height: 12),
                // Surat Undangan Section
                _buildSuratUndanganSection(item),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── SURAT PERINGATAN SECTION ───
  Widget _buildSuratPeringatanSection(
    Map<String, dynamic> item, {
    BuildContext? modalContext,
  }) {
    final sp = item['suratPeringatan'];
    final hasSP = sp != null && sp.toString().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient:
            hasSP
                ? const LinearGradient(
                  colors: [Color(0x0F8B5CF6), Color(0x0FA78BFA)],
                )
                : null,
        color: hasSP ? null : const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasSP ? const Color(0x338B5CF6) : const Color(0xFFe2e8f0),
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors:
                    hasSP
                        ? [const Color(0xFF8b5cf6), const Color(0xFFa78bfa)]
                        : [Colors.grey[300]!, Colors.grey[400]!],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow:
                  hasSP
                      ? [
                        BoxShadow(
                          color: const Color(0xFF8b5cf6).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                      : null,
            ),
            child: const Icon(Icons.description, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dokumen Surat Peringatan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: hasSP ? const Color(0xFF7c3aed) : Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasSP ? 'File PDF telah tersedia untuk dilihat atau diunduh' : 'Belum ada dokumen SP',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          // Action buttons
          if (hasSP) ...[
            GestureDetector(
              onTap: () => _openSuratPeringatan(sp.toString()),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8b5cf6), Color(0xFFa78bfa)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Lihat SP',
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
            const SizedBox(width: 6),
            GestureDetector(
              onTap:
                  () => _downloadSuratPeringatan(
                    sp.toString(),
                    item['nis'] ?? '',
                    modalContext: modalContext,
                  ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent1],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.download, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Unduh SP',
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
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Belum tersedia',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[500],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _buildSpUrl(String spPath) {
    if (spPath.startsWith('http://') || spPath.startsWith('https://')) {
      return ApiConfig.fixUrl(spPath);
    } else if (spPath.startsWith('/uploads/') ||
        spPath.startsWith('uploads/')) {
      final path = spPath.startsWith('/') ? spPath : '/$spPath';
      return '${ApiConfig.baseUrl}$path';
    } else {
      return '${ApiConfig.baseUrl}/uploads/surat-peringatan/$spPath';
    }
  }

  Future<void> _openSuratPeringatan(String spPath) async {
    try {
      final spUrl = _buildSpUrl(spPath);
      final uri = Uri.parse(spUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening SP: $e');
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

  Future<void> _downloadSuratPeringatan(
    String spPath,
    String nis, {
    BuildContext? modalContext,
  }) async {
    // Capture navigator before async gap to avoid BuildContext warning
    final navigator =
        modalContext != null && Navigator.canPop(modalContext)
            ? Navigator.of(modalContext)
            : null;

    try {
      final spUrl = _buildSpUrl(spPath);
      final response = await http.get(Uri.parse(spUrl));

      if (response.statusCode == 200) {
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
          final fileName = 'Surat_Peringatan_$nis.pdf';
          final filePath = '${downloadDir.path}/$fileName';
          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          // Close the detail modal if called from within it
          if (navigator != null && navigator.canPop()) {
            navigator.pop();
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Surat peringatan berhasil di simpan di folder Download',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Color(0xFF10b981),
                duration: Duration(seconds: 4),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error downloading SP: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengunduh dokumen. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ─── SURAT UNDANGAN SECTION ───
  Widget _buildSuratUndanganSection(
    Map<String, dynamic> item, {
    BuildContext? modalContext,
  }) {
    final su = item['suratUndangan'];
    final hasSU = su != null && su.toString().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient:
            hasSU
                ? const LinearGradient(
                  colors: [Color(0x0F3B82F6), Color(0x0F60A5FA)],
                )
                : null,
        color: hasSU ? null : const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasSU ? const Color(0x333B82F6) : const Color(0xFFe2e8f0),
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors:
                    hasSU
                        ? [const Color(0xFF3b82f6), const Color(0xFF60a5fa)]
                        : [Colors.grey[300]!, Colors.grey[400]!],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow:
                  hasSU
                      ? [
                        BoxShadow(
                          color: const Color(0xFF3b82f6).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                      : null,
            ),
            child: const Icon(Icons.email, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dokumen Surat Undangan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: hasSU ? const Color(0xFF2563eb) : Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasSU ? 'File PDF telah tersedia untuk dilihat atau diunduh' : 'Belum ada surat undangan',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          // Action buttons
          if (hasSU) ...[
            GestureDetector(
              onTap: () => _openSuratUndangan(su.toString()),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3b82f6), Color(0xFF60a5fa)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Lihat',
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
            const SizedBox(width: 6),
            GestureDetector(
              onTap:
                  () => _downloadSuratUndangan(
                    su.toString(),
                    item['nis'] ?? '',
                    modalContext: modalContext,
                  ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent1],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.download, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Unduh',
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
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Belum tersedia',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[500],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _buildSuUrl(String suPath) {
    if (suPath.startsWith('http://') || suPath.startsWith('https://')) {
      return ApiConfig.fixUrl(suPath);
    } else if (suPath.startsWith('/uploads/') ||
        suPath.startsWith('uploads/')) {
      final path = suPath.startsWith('/') ? suPath : '/$suPath';
      return '${ApiConfig.baseUrl}$path';
    } else {
      return '${ApiConfig.baseUrl}/uploads/surat-undangan/$suPath';
    }
  }

  Future<void> _openSuratUndangan(String suPath) async {
    try {
      final suUrl = _buildSuUrl(suPath);
      final uri = Uri.parse(suUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error opening SU: $e');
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

  Future<void> _downloadSuratUndangan(
    String suPath,
    String nis, {
    BuildContext? modalContext,
  }) async {
    // Capture navigator before async gap to avoid BuildContext warning
    final navigator =
        modalContext != null && Navigator.canPop(modalContext)
            ? Navigator.of(modalContext)
            : null;

    try {
      final suUrl = _buildSuUrl(suPath);
      final response = await http.get(Uri.parse(suUrl));

      if (response.statusCode == 200) {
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
          final fileName = 'Surat_Undangan_$nis.pdf';
          final filePath = '${downloadDir.path}/$fileName';
          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          // Close the detail modal if called from within it
          if (navigator != null && navigator.canPop()) {
            navigator.pop();
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Surat undangan berhasil di simpan di folder Download',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Color(0xFF10b981),
                duration: Duration(seconds: 4),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error downloading SU: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengunduh dokumen. Silakan coba lagi.'),
            backgroundColor: Colors.red,
          ),
        );
      }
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

  Widget _buildDetailModal(Map<String, dynamic> item) {
    final pelanggaranList =
        item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
    final totalSkor = item['totalPoin'] as int? ?? 0;

    // Color based on score
    Color skorColor;
    Color skorBgColor;
    if (totalSkor >= 100) {
      skorColor = const Color(0xFFdc2626);
      skorBgColor = const Color(0xFFfee2e2);
    } else if (totalSkor >= 50) {
      skorColor = const Color(0xFFd97706);
      skorBgColor = const Color(0xFFfef3c7);
    } else {
      skorColor = const Color(0xFF059669);
      skorBgColor = const Color(0xFFd1fae5);
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Header with gradient
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.accent1],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                // Handle Bar
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Detail Histori Pelanggaran Anak',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item['namaSiswa']} - ${item['nis'] ?? ''}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Cards Row (3 cards)
                  Row(
                    children: [
                      // Jumlah Pelanggaran
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFe0f2fe), Color(0xFFbae6fd)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Jumlah Pelanggaran',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${pelanggaranList.length}',
                                style: const TextStyle(
                                  color: Color(0xFF0369a1),
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Total Skor Kumulatif
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: skorBgColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Total Skor Kumulatif',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$totalSkor',
                                style: TextStyle(
                                  color: skorColor,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Sanksi
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFf3e8ff), Color(0xFFe9d5ff)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Sanksi',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _getSanksi(totalSkor),
                                style: const TextStyle(
                                  color: Color(0xFF7c3aed),
                                  fontSize: 12,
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
                  const SizedBox(height: 16),

                  // Dokumen Surat Peringatan
                  _buildSuratPeringatanSection(item, modalContext: context),
                  const SizedBox(height: 12),

                  // Dokumen Surat Undangan
                  _buildSuratUndanganSection(item, modalContext: context),
                  const SizedBox(height: 20),

                  // Daftar Pelanggaran Anak Title
                  const Text(
                    'Daftar Pelanggaran Anak',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Table Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(8),
                        topRight: Radius.circular(8),
                      ),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            'No',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(
                          width: 58,
                          child: Text(
                            'Tanggal',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Jenis Pelanggaran',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            'Point',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            'Jumlah',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            'Total Skor',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Table Data
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFe2e8f0),
                      ),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(8),
                        bottomRight: Radius.circular(8),
                      ),
                    ),
                    child: pelanggaranList.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(20),
                            child: const Center(
                              child: Text(
                                'Tidak ada data pelanggaran',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: pelanggaranList.length,
                            itemBuilder: (context, index) {
                              final p = pelanggaranList[index];
                              final isEven = index % 2 == 0;
                              final point = p['poin'] ?? 0;
                              final jumlah = p['jumlah'] ?? 1;
                              // Calculate individual point from totalSkor/jumlah if possible
                              final individualPoint = jumlah > 0 ? (point is int ? (point / jumlah).round() : point) : point;
                              final totalSkorItem = point;

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isEven
                                      ? Colors.white
                                      : const Color(0xFFf8fafc),
                                  border: index < pelanggaranList.length - 1
                                      ? const Border(
                                          bottom: BorderSide(
                                            color: Color(0xFFe2e8f0),
                                          ),
                                        )
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 28,
                                      child: Text(
                                        '${index + 1}',
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 11,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 58,
                                      child: Text(
                                        item['date'] ?? '-',
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 10,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        p['jenisPelanggaran'] ?? '-',
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 38,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF10b981),
                                              Color(0xFF34d399),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '$individualPoint',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 38,
                                      child: Text(
                                        '$jumlah',
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 48,
                                      child: Text(
                                        '$totalSkorItem',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),

                ],
              ),
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFf1f5f9),
                  foregroundColor: Colors.grey[700],
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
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

