import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DataBimbinganScreen extends StatefulWidget {
  const DataBimbinganScreen({super.key});

  @override
  State<DataBimbinganScreen> createState() => _DataBimbinganScreenState();
}

class _DataBimbinganScreenState extends State<DataBimbinganScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String _filterJenis = '';
  DateTime? _filterTanggal;
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _bimbinganData = [];
  List<Map<String, dynamic>> _siswaOptions = [];

  // Jenis bimbingan options - dynamically fetched from database
  List<String> _jenisOptions = [];

  @override
  void initState() {
    super.initState();
    _fetchBimbingan();
    _fetchSiswaOptions();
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

  Future<void> _fetchBimbingan() async {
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
                      'siswaId': item['siswa_id'],
                      'nis': item['siswa']?['nis'] ?? '-',
                      'namaSiswa': item['siswa']?['nama_siswa'] ?? '-',
                      'jurusan': item['siswa']?['jurusan'] ?? '-',
                      'namaKonselor': item['nama_konselor'] ?? '-',
                      'konselorId': item['konselor_id'],
                      'tanggal': _formatDate(item['tanggal']),
                      'originalTanggal': item['tanggal'],
                      'jenis': item['jenis'] ?? '-',
                      'isi': item['isi'] ?? '-',
                      'tindakan': item['tindakan'] ?? '-',
                      'updatedAt': item['updated_at'] ?? item['created_at'] ?? '',
                    },
                  )
                  .toList();

          // Sort by updatedAt descending (newest first)
          transformedData.sort((a, b) {
            final aTime = a['updatedAt']?.toString() ?? '';
            final bTime = b['updatedAt']?.toString() ?? '';
            if (aTime.isEmpty && bTime.isEmpty) {
              final aId = a['id'] ?? 0;
              final bId = b['id'] ?? 0;
              return bId.compareTo(aId);
            }
            return bTime.compareTo(aTime);
          });

          setState(() {
            _bimbinganData = List<Map<String, dynamic>>.from(transformedData);
            // Extract unique jenis options from the fetched data
            _extractJenisOptions();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching bimbingan: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Extract unique jenis values from bimbingan data
  void _extractJenisOptions() {
    final Set<String> uniqueJenis = {};
    for (var item in _bimbinganData) {
      final jenis = item['jenis']?.toString().trim() ?? '';
      if (jenis.isNotEmpty && jenis != '-') {
        uniqueJenis.add(jenis);
      }
    }
    _jenisOptions = uniqueJenis.toList()..sort();
  }

  Future<void> _fetchSiswaOptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          final siswaList =
              (result['data'] as List)
                  .map(
                    (item) => {
                      'id': item['id_siswa'],
                      'nis': item['nis'] ?? '',
                      'nama': item['nama_siswa'] ?? '',
                      'jurusan': item['jurusan'] ?? '-',
                    },
                  )
                  .toList();

          setState(() {
            _siswaOptions = List<Map<String, dynamic>>.from(siswaList);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching siswa options: $e');
    }
  }

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterJenis = '';
      _filterTanggal = null;
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchBimbingan();
    _fetchSiswaOptions();
  }

  List<Map<String, dynamic>> get _filteredBimbingan {
    return _bimbinganData.where((item) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          item['namaSiswa'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
          item['nis'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
          item['namaKonselor'].toLowerCase().contains(
            _searchTerm.toLowerCase(),
          );

      final matchesJenis =
          _filterJenis.isEmpty ||
          item['jenis'].toLowerCase() == _filterJenis.toLowerCase();

      // Filter by date (exact match)
      bool matchesDate = true;
      if (_filterTanggal != null) {
        final itemDateStr = item['originalTanggal'] as String?;
        if (itemDateStr != null && itemDateStr.isNotEmpty) {
          try {
            final itemDate = DateTime.parse(itemDateStr);
            final filterDate = DateTime(
              _filterTanggal!.year,
              _filterTanggal!.month,
              _filterTanggal!.day,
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

      return matchesSearch && matchesJenis && matchesDate;
    }).toList();
  }

  Future<void> _selectTanggal(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterTanggal ?? DateTime.now(),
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
        _filterTanggal = picked;
        _currentPage = 1;
      });
    }
  }

  Widget _buildDateFilterButton() {
    return GestureDetector(
      onTap: () => _selectTanggal(context),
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
                _filterTanggal != null
                    ? '${_filterTanggal!.day.toString().padLeft(2, '0')}-${_filterTanggal!.month.toString().padLeft(2, '0')}-${_filterTanggal!.year}'
                    : 'Tanggal',
                style: TextStyle(
                  color: _filterTanggal != null
                      ? AppColors.primary
                      : Colors.grey[500],
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_filterTanggal != null)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _filterTanggal = null;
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

  List<Map<String, dynamic>> get _paginatedBimbingan {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredBimbingan.length) return [];
    return _filteredBimbingan.sublist(
      startIndex,
      endIndex > _filteredBimbingan.length
          ? _filteredBimbingan.length
          : endIndex,
    );
  }

  int get _totalPages => (_filteredBimbingan.length / _itemsPerPage).ceil();

  Future<void> _showAddBimbinganModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => TambahDataBimbinganModal(siswaOptions: _siswaOptions),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchBimbingan();
    }
  }

  Future<void> _showEditBimbinganModal(Map<String, dynamic> bimbingan) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => EditDataBimbinganModal(
            bimbinganData: bimbingan,
            siswaOptions: _siswaOptions,
          ),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchBimbingan();
    }
  }

  Future<void> _showDetailBimbinganModal(Map<String, dynamic> bimbingan) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailDataBimbinganModal(bimbinganData: bimbingan),
    );
  }

  Future<void> _showDeleteConfirmation(Map<String, dynamic> bimbingan) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) =>
              DeleteBimbinganConfirmationDialog(bimbinganData: bimbingan),
    );

    if (result == true) {
      _fetchBimbingan();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Data Bimbingan',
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

          // Table/List
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                      ),
                    )
                    : _buildBimbinganList(),
          ),

          // Pagination
          if (!_isLoading && _filteredBimbingan.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildStatCard() {
    return Container(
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
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_outlined,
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
                  'Total Bimbingan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_bimbinganData.length}',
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
      onTap: _showAddBimbinganModal,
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
              hintText: 'Cari nama siswa, NIS, atau konselor...',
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

              // Filter Tanggal (Sebelah Kanan Filter Jenis)
              Expanded(
                child: _buildDateFilterButton(),
              ),
              const SizedBox(width: 12),

              // Refresh Button
              GestureDetector(
                onTap: _handleRefresh,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: AppColors.secondary,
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

  Widget _buildBimbinganList() {
    if (_filteredBimbingan.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Data bimbingan tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchBimbingan,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedBimbingan.length,
        itemBuilder:
            (context, index) => _buildBimbinganCard(_paginatedBimbingan[index]),
      ),
    );
  }

  Widget _buildBimbinganCard(Map<String, dynamic> bimbingan) {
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
          onTap: () => _showDetailBimbinganModal(bimbingan),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Nama Siswa & Tanggal
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.assignment_outlined,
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
                            bimbingan['namaSiswa'],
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
                                    bimbingan['nis'] ?? '-',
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
                                    bimbingan['jurusan'] ?? '-',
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
                                    Icons.calendar_today,
                                    size: 12,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    bimbingan['tanggal'],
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
                    _buildJenisBadge(bimbingan['jenis']),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Konselor
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 16,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Konselor: ',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    ),
                    Expanded(
                      child: Text(
                        bimbingan['namaKonselor'],
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Isi Bimbingan (preview)
                Text(
                  bimbingan['isi'],
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 12),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildActionButton(
                      Icons.visibility,
                      AppColors.secondary,
                      () => _showDetailBimbinganModal(bimbingan),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.edit,
                      AppColors.accent1,
                      () => _showEditBimbinganModal(bimbingan),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.delete,
                      Colors.red,
                      () => _showDeleteConfirmation(bimbingan),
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

  Widget _buildJenisBadge(String jenis) {
    Color badgeColor;
    switch (jenis.toLowerCase()) {
      case 'pribadi':
        badgeColor = Colors.purple;
        break;
      case 'kedisiplinan':
        badgeColor = Colors.orange;
        break;
      case 'karir':
        badgeColor = AppColors.accent1;
        break;
      case 'sosial':
        badgeColor = AppColors.success;
        break;
      case 'belajar':
        badgeColor = AppColors.secondary;
        break;
      case 'referal':
        badgeColor = Colors.blue;
        break;
      case 'informasi':
        badgeColor = Colors.indigo;
        break;
      case 'home visit':
        badgeColor = Colors.teal;
        break;
      default:
        badgeColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        jenis,
        style: TextStyle(
          color: badgeColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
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
      _filteredBimbingan.length,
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
            '$startIndex - $endIndex dari ${_filteredBimbingan.length}',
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
