import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DaftarPelanggaranScreen extends StatefulWidget {
  const DaftarPelanggaranScreen({super.key});

  @override
  State<DaftarPelanggaranScreen> createState() =>
      _DaftarPelanggaranScreenState();
}

class _DaftarPelanggaranScreenState extends State<DaftarPelanggaranScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _daftarPelanggaranData = [];
  List<Map<String, dynamic>> _siswaOptions = [];
  List<Map<String, dynamic>> _pelanggaranOptions = [];
  List<String> _jenisOptions = [];
  bool _isLoading = true;
  String _searchTerm = '';
  String _filterJenis = '';
  String _filterDate = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllData() async {
    await Future.wait([
      _fetchDaftarPelanggaran(),
      _fetchSiswaOptions(),
      _fetchPelanggaranOptions(),
    ]);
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

  String _getSanksiFromTotal(int total) {
    if (total >= 100) return 'Drop Out';
    if (total >= 75) return 'Surat Peringatan 3';
    if (total >= 50) return 'Surat Peringatan 2';
    if (total >= 25) return 'Surat Peringatan 1';
    if (total > 0) return 'Peringatan Lisan';
    return '-';
  }

  Future<void> _fetchDaftarPelanggaran() async {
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
                'keterangan': item['keterangan'] ?? '',
                'hukuman': item['hukuman_diberikan'] ?? '-',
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
                  'pelanggaranId': item['pelanggaran_id'],
                  'namaPelanggaran':
                      item['pelanggaran']?['jenis_pelanggaran'] ?? '-',
                  'jenisPelanggaran':
                      item['pelanggaran']?['jenis_pelanggaran'] ?? '-',
                  'kodePelanggaran':
                      item['pelanggaran']?['kode_pelanggaran'] ?? '-',
                  'point': point,
                  'jumlahPelanggaran': jumlah,
                  'totalSkor': point * jumlah,
                });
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
                final jumlahPelanggaran = pelanggaranList.length;

                return {
                  'id':
                      pelanggaranList.isNotEmpty
                          ? pelanggaranList[0]['id']
                          : null,
                  'siswaId': group['siswaId'],
                  'nis': group['nis'],
                  'namaSiswa': group['namaSiswa'],
                  'jurusan': group['jurusan'],
                  'pelanggaranList': pelanggaranList,
                  'jumlahPelanggaran': jumlahPelanggaran,
                  'totalSkor': totalSkorKumulatif,
                  'hukuman': _getSanksiFromTotal(totalSkorKumulatif),
                  'keterangan': group['keterangan'],
                  'date': group['date'],
                  'originalDate': group['originalDate'],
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
            _daftarPelanggaranData = transformedData;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching daftar pelanggaran: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchSiswaOptions() async {
    try {
      final token = await _getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          setState(() {
            _siswaOptions =
                (result['data'] as List)
                    .map(
                      (siswa) => {
                        'id': siswa['id_siswa'],
                        'nis': siswa['nis'] ?? '-',
                        'nama': siswa['nama_siswa'] ?? '-',
                        'jurusan': siswa['jurusan'] ?? '-',
                      },
                    )
                    .toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching siswa options: $e');
    }
  }

  Future<void> _fetchPelanggaranOptions() async {
    try {
      final token = await _getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/pelanggaran'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          final List<String> uniqueJenis = [];
          final List<Map<String, dynamic>> options = [];

          for (var pel in result['data']) {
            options.add({
              'id': pel['id_pelanggaran'],
              'kode': pel['kode_pelanggaran'] ?? '-',
              'nama': pel['jenis_pelanggaran'] ?? '-',
              'jenis': pel['jenis_pelanggaran'] ?? '-',
              'point': pel['point'] ?? 0,
              'hukuman': pel['hukuman'] ?? '-',
            });

            final jenis = pel['jenis_pelanggaran']?.toString() ?? '';
            if (jenis.isNotEmpty && !uniqueJenis.contains(jenis)) {
              uniqueJenis.add(jenis);
            }
          }

          setState(() {
            _pelanggaranOptions = options;
            _jenisOptions = uniqueJenis;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching pelanggaran options: $e');
    }
  }

  List<Map<String, dynamic>> get _filteredData {
    return _daftarPelanggaranData.where((item) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          (item['nis']?.toString().toLowerCase().contains(
                _searchTerm.toLowerCase(),
              ) ??
              false) ||
          (item['namaSiswa']?.toString().toLowerCase().contains(
                _searchTerm.toLowerCase(),
              ) ??
              false) ||
          (item['pelanggaranList'] as List<Map<String, dynamic>>?)?.any(
                (p) =>
                    p['namaPelanggaran']?.toString().toLowerCase().contains(
                      _searchTerm.toLowerCase(),
                    ) ??
                    false,
              ) ==
              true;

      final matchesJenis =
          _filterJenis.isEmpty ||
          (item['pelanggaranList'] as List<Map<String, dynamic>>?)?.any(
                (p) => p['jenisPelanggaran'] == _filterJenis,
              ) ==
              true;

      final matchesDate =
          _filterDate.isEmpty || item['originalDate'] == _filterDate;

      return matchesSearch && matchesJenis && matchesDate;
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

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterJenis = '';
      _filterDate = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchDaftarPelanggaran();
    _fetchSiswaOptions();
    _fetchPelanggaranOptions();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _filterDate.isNotEmpty ? DateTime.parse(_filterDate) : DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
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
        _filterDate =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        _currentPage = 1;
      });
    }
  }

  void _showTambahModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => TambahDaftarPelanggaranModal(
            siswaOptions: _siswaOptions,
            pelanggaranOptions: _pelanggaranOptions,
            onSave: _handleSaveData,
          ),
    );
  }

  void _showDetailModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailDaftarPelanggaranModal(data: data),
    );
  }

  void _showEditModal(Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => EditDaftarPelanggaranModal(
            data: data,
            siswaOptions: _siswaOptions,
            pelanggaranOptions: _pelanggaranOptions,
            onSave: _handleUpdateData,
          ),
    );
  }

  void _showDeleteDialog(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder:
          (context) => DeleteDaftarPelanggaranConfirmationDialog(
            data: data,
            onDelete: () => _handleDeleteData(data),
          ),
    );
  }

  Future<void> _handleSaveData(Map<String, dynamic> newData) async {
    try {
      final token = await _getToken();
      final siswaId = newData['siswaId'];
      final pelanggaranList =
          newData['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

      if (pelanggaranList.isEmpty) {
        _showSnackBar('Minimal satu pelanggaran harus dipilih', isError: true);
        return;
      }

      bool allSuccess = true;
      for (var item in pelanggaranList) {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: json.encode({
            'siswa_id': siswaId,
            'pelanggaran_id': item['pelanggaranId'],
            'tanggal':
                newData['tanggal'] ??
                DateTime.now().toIso8601String().split('T')[0],
            'jumlah_pelanggaran': item['jumlahPelanggaran'] ?? 1,
            'point': item['point'] ?? 0,
            'hukuman_diberikan': newData['hukuman'],
            'keterangan': newData['keterangan'],
            'status': 'Aktif',
          }),
        );

        final result = json.decode(response.body);
        if (result['success'] != true) {
          allSuccess = false;
        }
      }

      if (allSuccess) {
        _showSnackBar('Data berhasil disimpan');
        _currentPage = 1;
        await _fetchDaftarPelanggaran();
      } else {
        _showSnackBar('Beberapa data gagal disimpan', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    }
  }

  Future<void> _handleUpdateData(Map<String, dynamic> updatedData) async {
    try {
      final token = await _getToken();
      final siswaId = updatedData['siswaId'];
      final pelanggaranList =
          updatedData['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
      final deletedIds = updatedData['deletedIds'] as List<int>? ?? [];

      // Delete removed records
      for (var id in deletedIds) {
        await http.delete(
          Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/$id'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
        );
      }

      // Update existing and create new records
      for (var item in pelanggaranList) {
        if (item['isExisting'] == true && item['id'] != null) {
          // Update existing
          await http.put(
            Uri.parse(
              '${ApiConfig.baseUrl}/api/daftar-pelanggaran/${item['id']}',
            ),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'siswa_id': siswaId,
              'pelanggaran_id': item['pelanggaranId'],
              'tanggal': updatedData['tanggal'],
              'jumlah_pelanggaran': item['jumlahPelanggaran'] ?? 1,
              'point': item['point'] ?? 0,
              'hukuman_diberikan': updatedData['hukuman'],
              'keterangan': updatedData['keterangan'],
              'status': 'Aktif',
            }),
          );
        } else {
          // Create new
          await http.post(
            Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: json.encode({
              'siswa_id': siswaId,
              'pelanggaran_id': item['pelanggaranId'],
              'tanggal': updatedData['tanggal'],
              'jumlah_pelanggaran': item['jumlahPelanggaran'] ?? 1,
              'point': item['point'] ?? 0,
              'hukuman_diberikan': updatedData['hukuman'],
              'keterangan': updatedData['keterangan'],
              'status': 'Aktif',
            }),
          );
        }
      }

      _showSnackBar('Data berhasil diperbarui');
      _currentPage = 1;
      await _fetchDaftarPelanggaran();
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    }
  }

  Future<void> _handleDeleteData(Map<String, dynamic> data) async {
    try {
      final token = await _getToken();
      final pelanggaranList =
          data['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];

      for (var item in pelanggaranList) {
        await http.delete(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/daftar-pelanggaran/${item['id']}',
          ),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
        );
      }

      _showSnackBar('Data berhasil dihapus');
      await _fetchDaftarPelanggaran();
    } catch (e) {
      _showSnackBar('Error: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : AppColors.success,
      ),
    );
  }

  Color _getSanksiColor(String sanksi) {
    final h = sanksi.toLowerCase();
    if (h.contains('drop out')) return Colors.red;
    if (h.contains('peringatan 3')) return Colors.orange.shade800;
    if (h.contains('peringatan 2')) return Colors.orange;
    if (h.contains('peringatan 1')) return Colors.amber;
    if (h.contains('peringatan lisan')) return AppColors.success;
    return Colors.grey;
  }

  Color _getPointColor(int point) {
    if (point >= 20) return Colors.red;
    if (point >= 10) return Colors.orange;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Daftar Pelanggaran',
      child: Column(
        children: [
          // Header dengan tombol tambah
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: _buildStatCard()),
                const SizedBox(width: 12),
                _buildAddButton(),
              ],
            ),
          ),

          // Search & Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSearchFilterSection(),
          ),

          // List
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                    : _buildPelanggaranList(),
          ),

          // Pagination
          if (!_isLoading && _filteredData.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildStatCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.tertiary],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Pelanggaran',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_daftarPelanggaranData.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _showTambahModal,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.success, Color(0xFF34d399)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.success.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_circle_outline, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text(
              'Tambah',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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
              hintText: 'Cari NIS, nama siswa, atau pelanggaran...',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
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

          // Filter Row
          Row(
            children: [
              // Filter Jenis
              Expanded(
                child: Container(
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
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[400],
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Semua Jenis'),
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
                ),
              ),
              const SizedBox(width: 8),

              // Filter Date
              Expanded(
                child: GestureDetector(
                  onTap: _selectDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFf8fafc),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFe2e8f0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _filterDate.isEmpty
                                ? 'Tanggal'
                                : _formatDate(_filterDate),
                            style: TextStyle(
                              color:
                                  _filterDate.isEmpty
                                      ? Colors.grey[500]
                                      : Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (_filterDate.isNotEmpty)
                          GestureDetector(
                            onTap:
                                () => setState(() {
                                  _filterDate = '';
                                  _currentPage = 1;
                                }),
                            child: const Icon(
                              Icons.clear,
                              size: 18,
                              color: Colors.grey,
                            ),
                          )
                        else
                          Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: Colors.grey[400],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Refresh Button
              GestureDetector(
                onTap: _handleRefresh,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPelanggaranList() {
    if (_filteredData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Data pelanggaran tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchDaftarPelanggaran,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedData.length,
        itemBuilder:
            (context, index) => _buildPelanggaranCard(_paginatedData[index]),
      ),
    );
  }

  Widget _buildPelanggaranCard(Map<String, dynamic> item) {
    final pelanggaranList =
        item['pelanggaranList'] as List<Map<String, dynamic>>? ?? [];
    final totalSkor = item['totalSkor'] as int? ?? 0;
    final sanksi = item['hukuman']?.toString() ?? '-';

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
          onTap: () => _showDetailModal(item),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Nama Siswa & Total Skor
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.tertiary],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['namaSiswa'] ?? '-',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.badge_outlined,
                                    size: 12,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item['nis'] ?? '-',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.school_outlined,
                                    size: 12,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item['jurusan'] ?? '-',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              if (item['date'] != null && item['date'].toString().isNotEmpty && item['date'] != '-')
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 12,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item['date'],
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getPointColor(totalSkor).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getPointColor(
                            totalSkor,
                          ).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        '$totalSkor poin',
                        style: TextStyle(
                          color: _getPointColor(totalSkor),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Pelanggaran List Preview
                ...pelanggaranList
                    .take(2)
                    .map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _getPointColor(p['point'] ?? 0),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                p['namaPelanggaran'] ?? '-',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _getPointColor(
                                  p['point'] ?? 0,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${p['point']} × ${p['jumlahPelanggaran']}',
                                style: TextStyle(
                                  color: _getPointColor(p['point'] ?? 0),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                if (pelanggaranList.length > 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+${pelanggaranList.length - 2} pelanggaran lainnya',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                // Sanksi & Actions
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getSanksiColor(sanksi).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.gavel,
                            size: 12,
                            color: _getSanksiColor(sanksi),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            sanksi,
                            style: TextStyle(
                              color: _getSanksiColor(sanksi),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Action Buttons
                    _buildActionButton(
                      Icons.visibility,
                      AppColors.accent1,
                      () => _showDetailModal(item),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.edit,
                      AppColors.secondary,
                      () => _showEditModal(item),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.delete,
                      Colors.red,
                      () => _showDeleteDialog(item),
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

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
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
}
