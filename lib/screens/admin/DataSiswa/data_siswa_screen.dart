import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DataSiswaScreen extends StatefulWidget {
  const DataSiswaScreen({super.key});

  @override
  State<DataSiswaScreen> createState() => _DataSiswaScreenState();
}

class _DataSiswaScreenState extends State<DataSiswaScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String _filterJurusan = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _siswaData = [];
  List<String> _jurusanOptions = [];

  @override
  void initState() {
    super.initState();
    _fetchSiswa();
    _fetchJurusanOptions();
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

  Future<void> _fetchJurusanOptions() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/siswa/jurusan-list'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          setState(() {
            _jurusanOptions = List<String>.from(result['data']);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching jurusan options: $e');
    }
  }

  Future<void> _fetchSiswa() async {
    setState(() => _isLoading = true);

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
          final transformedData =
              (result['data'] as List)
                  .map(
                    (siswa) => {
                      'id': siswa['id_siswa'],
                      'nis': siswa['nis'] ?? '',
                      'namaSiswa': siswa['nama_siswa'] ?? '',
                      'tempatLahir': siswa['tempat_lahir'] ?? '',
                      'tanggalLahir': _formatDate(siswa['tanggal_lahir']),
                      'originalTanggalLahir': siswa['tanggal_lahir'],
                      'agama': siswa['agama'] ?? '',
                      'alamat': siswa['alamat'] ?? '',
                      'telepon': siswa['telepon'] ?? '',
                      'jurusan': siswa['jurusan'] ?? '',
                      'hobi': siswa['hobi'] ?? '-',
                      'citaCita': siswa['cita_cita'] ?? '-',
                      'updatedAt': siswa['updated_at'] ?? siswa['created_at'] ?? '',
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
            _siswaData = List<Map<String, dynamic>>.from(transformedData);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching siswa: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterJurusan = '';
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchSiswa();
  }

  List<Map<String, dynamic>> get _filteredSiswa {
    return _siswaData.where((siswa) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          siswa['namaSiswa'].toLowerCase().contains(
            _searchTerm.toLowerCase(),
          ) ||
          siswa['nis'].toLowerCase().contains(_searchTerm.toLowerCase());

      final matchesJurusan =
          _filterJurusan.isEmpty || siswa['jurusan'] == _filterJurusan;

      return matchesSearch && matchesJurusan;
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedSiswa {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredSiswa.length) return [];
    return _filteredSiswa.sublist(
      startIndex,
      endIndex > _filteredSiswa.length ? _filteredSiswa.length : endIndex,
    );
  }

  int get _totalPages => (_filteredSiswa.length / _itemsPerPage).ceil();

  Future<void> _showAddSiswaModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => TambahDataSiswaModal(
            jurusanOptions:
                _jurusanOptions.isEmpty
                    ? ['TEI', 'TITL', 'TPM', 'APL', 'DKV']
                    : _jurusanOptions,
          ),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchSiswa();
      _fetchJurusanOptions();
    }
  }

  Future<void> _showEditSiswaModal(Map<String, dynamic> siswa) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => EditDataSiswaModal(
            siswaData: siswa,
            jurusanOptions:
                _jurusanOptions.isEmpty
                    ? ['TEI', 'TITL', 'TPM', 'APL', 'DKV']
                    : _jurusanOptions,
          ),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchSiswa();
      _fetchJurusanOptions();
    }
  }

  Future<void> _showDetailSiswaModal(Map<String, dynamic> siswa) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetailDataSiswaModal(siswaData: siswa),
    );
  }

  Future<void> _showDeleteConfirmation(Map<String, dynamic> siswa) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteSiswaConfirmationDialog(siswaData: siswa),
    );

    if (result == true) {
      _fetchSiswa();
    }
  }

  Future<void> _showImportModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ImportDataSiswaModal(),
    );

    if (result == true) {
      _fetchSiswa();
      _fetchJurusanOptions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Data Siswa',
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
                    : _buildSiswaList(),
          ),

          // Pagination
          if (!_isLoading && _filteredSiswa.isNotEmpty) _buildPagination(),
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
            child: const Icon(Icons.school, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Siswa',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_siswaData.length}',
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
      onTap: _showAddSiswaModal,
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
              hintText: 'Cari nama atau NIS...',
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
              // Filter Jurusan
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
                      value: _filterJurusan.isEmpty ? null : _filterJurusan,
                      hint: Text(
                        'Semua Jurusan',
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[400],
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Semua Jurusan'),
                        ),
                        ...(_jurusanOptions.isEmpty
                                ? ['TEI', 'TITL', 'TPM', 'APL', 'DKV']
                                : _jurusanOptions)
                            .map(
                              (jurusan) => DropdownMenuItem(
                                value: jurusan,
                                child: Text(jurusan),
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

  Widget _buildSiswaList() {
    if (_filteredSiswa.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.school_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Data siswa tidak ditemukan',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchSiswa,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedSiswa.length,
        itemBuilder:
            (context, index) => _buildSiswaCard(_paginatedSiswa[index]),
      ),
    );
  }

  Widget _buildSiswaCard(Map<String, dynamic> siswa) {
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
          onTap: () => _showDetailSiswaModal(siswa),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  children: [
                    // Avatar
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.secondary, AppColors.tertiary],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          siswa['namaSiswa']?.isNotEmpty == true
                              ? siswa['namaSiswa'][0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Name & NIS
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            siswa['namaSiswa'] ?? '-',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIS: ${siswa['nis'] ?? '-'}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Jurusan Badge
                    _buildJurusanBadge(siswa['jurusan'] ?? ''),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Info Row
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                        Icons.phone,
                        siswa['telepon'] ?? '-',
                      ),
                    ),
                    Expanded(
                      child: _buildInfoItem(
                        Icons.calendar_today,
                        siswa['tanggalLahir'] ?? '-',
                      ),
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
                      () => _showDetailSiswaModal(siswa),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.edit,
                      AppColors.accent1,
                      () => _showEditSiswaModal(siswa),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.delete,
                      Colors.red,
                      () => _showDeleteConfirmation(siswa),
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

  Widget _buildJurusanBadge(String jurusan) {
    Color badgeColor;
    switch (jurusan.toUpperCase()) {
      case 'TEI':
        badgeColor = const Color(0xFF3b82f6);
        break;
      case 'TITL':
        badgeColor = const Color(0xFF8b5cf6);
        break;
      case 'TPM':
        badgeColor = const Color(0xFFf59e0b);
        break;
      case 'APL':
        badgeColor = AppColors.success;
        break;
      case 'DKV':
        badgeColor = const Color(0xFFec4899);
        break;
      default:
        badgeColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        jurusan,
        style: TextStyle(
          color: badgeColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[400]),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
      _filteredSiswa.length,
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
            '$startIndex - $endIndex dari ${_filteredSiswa.length}',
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
