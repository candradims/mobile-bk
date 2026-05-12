import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DataOrangTuaScreen extends StatefulWidget {
  const DataOrangTuaScreen({super.key});

  @override
  State<DataOrangTuaScreen> createState() => _DataOrangTuaScreenState();
}

class _DataOrangTuaScreenState extends State<DataOrangTuaScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String _filterStatus = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _orangTuaData = [];
  List<Map<String, dynamic>> _siswaOptions = [];

  @override
  void initState() {
    super.initState();
    _fetchOrangTua();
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

  Future<void> _fetchSiswaOptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          setState(() {
            _siswaOptions =
                (result['data'] as List)
                    .map(
                      (siswa) => {
                        'id': siswa['id_siswa'],
                        'nis': siswa['nis'] ?? '',
                        'nama': siswa['nama_siswa'] ?? '',
                        'jurusan': siswa['jurusan'] ?? '',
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

  Future<void> _fetchOrangTua() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          final transformedData =
              (result['data'] as List)
                  .map(
                    (item) => {
                      'id': item['id_orangtua'],
                      'siswaId': item['siswa_id'],
                      'nis': item['siswa']?['nis'] ?? '-',
                      'namaSiswa': item['siswa']?['nama_siswa'] ?? '-',
                      'jurusan': item['siswa']?['jurusan'] ?? '-',
                      'namaAyah': item['nama_ayah'] ?? '',
                      'tempatLahirAyah': item['tempat_lahir_ayah'] ?? '-',
                      'tanggalLahirAyah': _formatDate(
                        item['tanggal_lahir_ayah'],
                      ),
                      'originalTanggalLahirAyah': item['tanggal_lahir_ayah'],
                      'namaIbu': item['nama_ibu'] ?? '',
                      'tempatLahirIbu': item['tempat_lahir_ibu'] ?? '-',
                      'tanggalLahirIbu': _formatDate(item['tanggal_lahir_ibu']),
                      'originalTanggalLahirIbu': item['tanggal_lahir_ibu'],
                      'alamat': item['alamat'] ?? '',
                      'telepon': item['telepon'] ?? '',
                      'status': item['status'] ?? 'Kawin',
                      'penggunaId': item['pengguna_id'],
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
            _orangTuaData = List<Map<String, dynamic>>.from(transformedData);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching orang tua: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterStatus = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchOrangTua();
    _fetchSiswaOptions();
  }

  List<Map<String, dynamic>> get _filteredOrangTua {
    return _orangTuaData.where((item) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          item['namaAyah'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
          item['namaIbu'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
          item['namaSiswa'].toLowerCase().contains(_searchTerm.toLowerCase()) ||
          item['nis'].toLowerCase().contains(_searchTerm.toLowerCase());

      final matchesStatus =
          _filterStatus.isEmpty || item['status'] == _filterStatus;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedOrangTua {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredOrangTua.length) return [];
    return _filteredOrangTua.sublist(
      startIndex,
      endIndex > _filteredOrangTua.length ? _filteredOrangTua.length : endIndex,
    );
  }

  int get _totalPages => (_filteredOrangTua.length / _itemsPerPage).ceil();

  Future<void> _showAddOrangTuaModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => TambahDataOrangTuaModal(siswaOptions: _siswaOptions),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchOrangTua();
    }
  }

  Future<void> _showEditOrangTuaModal(Map<String, dynamic> orangTua) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => EditDataOrangTuaModal(
            orangTuaData: orangTua,
            siswaOptions: _siswaOptions,
          ),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchOrangTua();
    }
  }

  Future<void> _showDetailOrangTuaModal(Map<String, dynamic> orangTua) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailDataOrangTuaModal(orangTuaData: orangTua),
    );
  }

  Future<void> _showDeleteConfirmation(Map<String, dynamic> orangTua) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => DeleteOrangTuaConfirmationDialog(orangTuaData: orangTua),
    );

    if (result == true) {
      _fetchOrangTua();
    }
  }

  Future<void> _showImportModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ImportDataOrangTuaModal(),
    );

    if (result == true) {
      _fetchOrangTua();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Data Orang Tua',
      child: Column(
        children: [
          // Header dengan tombol import dan tambah
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: _buildStatCard()),
                const SizedBox(width: 12),
                _buildImportButton(),
                const SizedBox(width: 8),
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
                    : _buildOrangTuaList(),
          ),

          // Pagination
          if (!_isLoading && _filteredOrangTua.isNotEmpty) _buildPagination(),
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
              Icons.family_restroom,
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
                  'Total Orang Tua',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_orangTuaData.length}',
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

  Widget _buildImportButton() {
    return GestureDetector(
      onTap: _showImportModal,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.accent1, AppColors.tertiary],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent1.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.upload_file, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text(
              'Import',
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

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _showAddOrangTuaModal,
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
            Icon(Icons.person_add, color: Colors.white, size: 28),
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
              hintText: 'Cari nama orang tua atau siswa...',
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
              // Filter Status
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
                      value: _filterStatus.isEmpty ? null : _filterStatus,
                      hint: Text(
                        'Semua Status',
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[400],
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: '',
                          child: Text('Semua Status'),
                        ),
                        DropdownMenuItem(value: 'Kawin', child: Text('Kawin')),
                        DropdownMenuItem(value: 'Cerai', child: Text('Cerai')),
                      ],
                      onChanged:
                          (value) => setState(() {
                            _filterStatus = value ?? '';
                            _currentPage = 1;
                          }),
                    ),
                  ),
                ),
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

  Widget _buildOrangTuaList() {
    if (_filteredOrangTua.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.family_restroom, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Data orang tua tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchOrangTua,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedOrangTua.length,
        itemBuilder:
            (context, index) => _buildOrangTuaCard(_paginatedOrangTua[index]),
      ),
    );
  }

  Widget _buildOrangTuaCard(Map<String, dynamic> orangTua) {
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
          onTap: () => _showDetailOrangTuaModal(orangTua),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Siswa Info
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
                          Icons.family_restroom,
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
                            'Orang Tua dari: ${orangTua['namaSiswa']}',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIS: ${orangTua['nis']} | ${orangTua['jurusan']}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(orangTua['status']),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Parents Info
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.man,
                                size: 16,
                                color: Colors.blue[400],
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'Ayah',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            orangTua['namaAyah'] ?? '-',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 40, color: Colors.grey[200]),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.woman,
                                  size: 16,
                                  color: Colors.pink[400],
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'Ibu',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              orangTua['namaIbu'] ?? '-',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Contact Info
                Row(
                  children: [
                    Icon(Icons.phone, size: 14, color: Colors.grey[400]),
                    const SizedBox(width: 6),
                    Text(
                      orangTua['telepon'] ?? '-',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildActionButton(
                      Icons.visibility,
                      AppColors.secondary,
                      () => _showDetailOrangTuaModal(orangTua),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.edit,
                      AppColors.accent1,
                      () => _showEditOrangTuaModal(orangTua),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.delete,
                      Colors.red,
                      () => _showDeleteConfirmation(orangTua),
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

  Widget _buildStatusBadge(String status) {
    final bool isKawin = status == 'Kawin';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isKawin ? AppColors.success : Colors.red).withValues(
          alpha: 0.1,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isKawin ? AppColors.success : Colors.red).withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isKawin ? Icons.check_circle : Icons.cancel,
            size: 12,
            color: isKawin ? AppColors.success : Colors.red,
          ),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: isKawin ? AppColors.success : Colors.red,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
      _filteredOrangTua.length,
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
            '$startIndex - $endIndex dari ${_filteredOrangTua.length}',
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
