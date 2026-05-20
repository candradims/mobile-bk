import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DataPelanggaranScreen extends StatefulWidget {
  const DataPelanggaranScreen({super.key});

  @override
  State<DataPelanggaranScreen> createState() => _DataPelanggaranScreenState();
}

class _DataPelanggaranScreenState extends State<DataPelanggaranScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String _filterSanksi = '';
  DateTime? _filterTanggal;
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _pelanggaranData = [];

  // Sanksi options untuk filter
  final List<String> _sanksiOptions = [
    'peringatan lisan',
    'surat peringatan 1',
    'surat peringatan 2',
    'surat peringatan 3',
    'drop out',
  ];

  @override
  void initState() {
    super.initState();
    _fetchPelanggaran();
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

  Future<void> _fetchPelanggaran() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/pelanggaran'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          final transformedData =
              (result['data'] as List)
                  .map(
                    (item) => {
                      'id': item['id_pelanggaran'],
                      'tanggal': _formatDate(item['tanggal']),
                      'originalTanggal': item['tanggal'],
                      'kodePelanggaran': item['kode_pelanggaran'] ?? '',
                      'jenisPelanggaran': item['jenis_pelanggaran'] ?? '',
                      'point': item['point'] ?? 0,
                      'hukuman': item['hukuman'] ?? '',
                      'isActive': item['is_active'] ?? true,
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
            _pelanggaranData = List<Map<String, dynamic>>.from(transformedData);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching pelanggaran: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleRefresh() {
    setState(() {
      _searchTerm = '';
      _filterSanksi = '';
      _filterTanggal = null;
      _searchController.clear();
      _currentPage = 1;
    });
    _fetchPelanggaran();
  }

  List<Map<String, dynamic>> get _filteredPelanggaran {
    return _pelanggaranData.where((item) {
      final matchesSearch =
          _searchTerm.isEmpty ||
          item['kodePelanggaran'].toLowerCase().contains(
            _searchTerm.toLowerCase(),
          ) ||
          item['jenisPelanggaran'].toLowerCase().contains(
            _searchTerm.toLowerCase(),
          );

      final matchesSanksi =
          _filterSanksi.isEmpty ||
          item['hukuman'].toLowerCase() == _filterSanksi.toLowerCase();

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

      return matchesSearch && matchesSanksi && matchesDate;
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

  List<Map<String, dynamic>> get _paginatedPelanggaran {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredPelanggaran.length) return [];
    return _filteredPelanggaran.sublist(
      startIndex,
      endIndex > _filteredPelanggaran.length
          ? _filteredPelanggaran.length
          : endIndex,
    );
  }

  int get _totalPages => (_filteredPelanggaran.length / _itemsPerPage).ceil();

  Future<void> _showAddPelanggaranModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const TambahDataPelanggaranModal(),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchPelanggaran();
    }
  }

  Future<void> _showEditPelanggaranModal(
    Map<String, dynamic> pelanggaran,
  ) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => EditDataPelanggaranModal(pelanggaranData: pelanggaran),
    );

    if (result == true) {
      _currentPage = 1;
      _fetchPelanggaran();
    }
  }

  Future<void> _showDetailPelanggaranModal(
    Map<String, dynamic> pelanggaran,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => DetailDataPelanggaranModal(pelanggaranData: pelanggaran),
    );
  }

  Future<void> _showDeleteConfirmation(Map<String, dynamic> pelanggaran) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) =>
              DeletePelanggaranConfirmationDialog(pelanggaranData: pelanggaran),
    );

    if (result == true) {
      _fetchPelanggaran();
    }
  }

  Future<void> _showImportModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ImportDataPelanggaranModal(),
    );

    if (result == true) {
      _fetchPelanggaran();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Data Master Pelanggaran',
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
                    : _buildPelanggaranList(),
          ),

          // Pagination
          if (!_isLoading && _filteredPelanggaran.isNotEmpty)
            _buildPagination(),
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
                  '${_pelanggaranData.length}',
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
      onTap: _showAddPelanggaranModal,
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
              hintText: 'Cari kode atau jenis pelanggaran...',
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
              // Filter Sanksi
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
                      value: _filterSanksi.isEmpty ? null : _filterSanksi,
                      hint: Text(
                        'Semua Sanksi',
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[400],
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Semua Sanksi'),
                        ),
                        ..._sanksiOptions.map(
                          (sanksi) => DropdownMenuItem(
                            value: sanksi,
                            child: Text(
                              _capitalizeWords(sanksi),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                      onChanged:
                          (value) => setState(() {
                            _filterSanksi = value ?? '';
                            _currentPage = 1;
                          }),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Filter Tanggal (Sebelah Kanan Filter Sanksi)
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

  String _capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  Widget _buildPelanggaranList() {
    if (_filteredPelanggaran.isEmpty) {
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
      onRefresh: _fetchPelanggaran,
      color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _paginatedPelanggaran.length,
        itemBuilder:
            (context, index) =>
                _buildPelanggaranCard(_paginatedPelanggaran[index]),
      ),
    );
  }

  Widget _buildPelanggaranCard(Map<String, dynamic> pelanggaran) {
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
          onTap: () => _showDetailPelanggaranModal(pelanggaran),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Kode & Tanggal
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
                          Icons.warning_amber_rounded,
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
                            pelanggaran['kodePelanggaran'],
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 12,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                pelanggaran['tanggal'],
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
                    _buildStatusBadge(pelanggaran['isActive']),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey[200], height: 1),
                const SizedBox(height: 12),

                // Jenis Pelanggaran
                Text(
                  pelanggaran['jenisPelanggaran'],
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 12),

                // Point & Sanksi
                Row(
                  children: [
                    // Point
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            size: 14,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pelanggaran['point']} Point',
                            style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Sanksi
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent1.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.gavel,
                              size: 14,
                              color: AppColors.accent1,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _capitalizeWords(pelanggaran['hukuman']),
                                style: const TextStyle(
                                  color: AppColors.accent1,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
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
                      () => _showDetailPelanggaranModal(pelanggaran),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.edit,
                      AppColors.accent1,
                      () => _showEditPelanggaranModal(pelanggaran),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      Icons.delete,
                      Colors.red,
                      () => _showDeleteConfirmation(pelanggaran),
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

  Widget _buildStatusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isActive ? AppColors.success : Colors.red).withValues(
          alpha: 0.1,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isActive ? AppColors.success : Colors.red).withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.cancel,
            size: 12,
            color: isActive ? AppColors.success : Colors.red,
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? 'Aktif' : 'Nonaktif',
            style: TextStyle(
              color: isActive ? AppColors.success : Colors.red,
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
      _filteredPelanggaran.length,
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
            '$startIndex - $endIndex dari ${_filteredPelanggaran.length}',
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
