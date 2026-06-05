import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import 'widgets/index.dart';

class DataWaliKelasScreen extends StatefulWidget {
  const DataWaliKelasScreen({super.key});

  @override
  State<DataWaliKelasScreen> createState() => _DataWaliKelasScreenState();
}

class _DataWaliKelasScreenState extends State<DataWaliKelasScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = '';
  String _filterJurusan = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;

  List<Map<String, dynamic>> _waliKelasData = [];
  List<String> _jurusanOptions = [];

  @override
  void initState() {
    super.initState();
    _fetchWaliKelas();
    _fetchJurusanOptions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  Future<void> _fetchWaliKelas() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/wali-kelas'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true && result['data'] != null) {
          final transformedData = (result['data'] as List).map((wk) => {
            'id': wk['id_wali_kelas'],
            'nip': wk['nip'] ?? '-',
            'nama': wk['nama'] ?? '',
            'jurusan': wk['jurusan'] ?? '',
            'updatedAt': wk['updated_at'] ?? wk['created_at'] ?? '',
          }).toList();

          transformedData.sort((a, b) {
            final aTime = a['updatedAt']?.toString() ?? '';
            final bTime = b['updatedAt']?.toString() ?? '';
            return bTime.compareTo(aTime);
          });

          setState(() {
            _waliKelasData = List<Map<String, dynamic>>.from(transformedData);
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching wali kelas: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleRefresh() {
    setState(() { _searchTerm = ''; _filterJurusan = ''; _searchController.clear(); _currentPage = 1; });
    _fetchWaliKelas();
  }

  List<Map<String, dynamic>> get _filteredData {
    return _waliKelasData.where((wk) {
      final matchesSearch = _searchTerm.isEmpty ||
          wk['nama'].toString().toLowerCase().contains(_searchTerm.toLowerCase()) ||
          wk['nip'].toString().toLowerCase().contains(_searchTerm.toLowerCase());
      final matchesJurusan = _filterJurusan.isEmpty || wk['jurusan'] == _filterJurusan;
      return matchesSearch && matchesJurusan;
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    if (startIndex >= _filteredData.length) return [];
    return _filteredData.sublist(startIndex, endIndex > _filteredData.length ? _filteredData.length : endIndex);
  }

  int get _totalPages => (_filteredData.length / _itemsPerPage).ceil();

  Future<void> _showAddModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => const TambahDataWaliKelasModal(),
    );
    if (result == true) { _currentPage = 1; _fetchWaliKelas(); _fetchJurusanOptions(); }
  }

  Future<void> _showEditModal(Map<String, dynamic> wk) async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => EditDataWaliKelasModal(
        waliKelasData: wk,
      ),
    );
    if (result == true) { _currentPage = 1; _fetchWaliKelas(); _fetchJurusanOptions(); }
  }

  Future<void> _showDetailModal(Map<String, dynamic> wk) async {
    await showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => DetailDataWaliKelasModal(waliKelasData: wk),
    );
  }

  Future<void> _showDeleteConfirmation(Map<String, dynamic> wk) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => DeleteWaliKelasConfirmationDialog(waliKelasData: wk),
    );
    if (result == true) { _fetchWaliKelas(); }
  }

  Future<void> _showImportModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => const ImportDataWaliKelasModal(),
    );
    if (result == true) { _fetchWaliKelas(); _fetchJurusanOptions(); }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Data Wali Kelas',
      child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Expanded(child: _buildStatCard()),
          const SizedBox(width: 12),
          _buildImportButton(),
          const SizedBox(width: 8),
          _buildAddButton(),
        ])),
        // Search & Filter
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _buildSearchFilterSection()),
        // List
        Expanded(child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.secondary))
            : _buildWaliKelasList()),
        // Pagination
        if (!_isLoading && _filteredData.isNotEmpty) _buildPagination(),
      ]),
    );
  }

  Widget _buildStatCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.secondary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.supervisor_account, color: Colors.white, size: 28)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Total Wali Kelas', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
          Text('${_waliKelasData.length}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
        ])),
      ]),
    );
  }

  Widget _buildImportButton() {
    return GestureDetector(
      onTap: _showImportModal,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.accent1, AppColors.tertiary]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.accent1.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.upload_file, color: Colors.white, size: 28),
          SizedBox(height: 4),
          Text('Import', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _showAddModal,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.success, Color(0xFF34d399)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.success.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.person_add, color: Colors.white, size: 28),
          SizedBox(height: 4),
          Text('Tambah', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _buildSearchFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(children: [
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() { _searchTerm = value; _currentPage = 1; }),
          decoration: InputDecoration(
            hintText: 'Cari NIP atau Nama...', hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
            suffixIcon: _searchTerm.isNotEmpty ? IconButton(icon: const Icon(Icons.clear, color: Colors.grey), onPressed: () { _searchController.clear(); setState(() { _searchTerm = ''; _currentPage = 1; }); }) : null,
            filled: true, fillColor: const Color(0xFFf8fafc),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: const Color(0xFFf8fafc), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFe2e8f0))),
            child: DropdownButtonHideUnderline(child: DropdownButton<String>(
              isExpanded: true, value: _filterJurusan.isEmpty ? null : _filterJurusan,
              hint: Text('Semua Jurusan', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[400]),
              items: [
                const DropdownMenuItem(value: '', child: Text('Semua Jurusan')),
                ...(_jurusanOptions.isEmpty ? ['TEI', 'TITL', 'TPM', 'APL', 'DKV'] : _jurusanOptions).map((j) => DropdownMenuItem(value: j, child: Text(j))),
              ],
              onChanged: (value) => setState(() { _filterJurusan = value ?? ''; _currentPage = 1; }),
            )),
          )),
          const SizedBox(width: 12),
          GestureDetector(onTap: _handleRefresh, child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.refresh, color: AppColors.secondary, size: 24),
          )),
        ]),
      ]),
    );
  }

  Widget _buildWaliKelasList() {
    if (_filteredData.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.supervisor_account_outlined, size: 64, color: Colors.grey[300]),
        const SizedBox(height: 16),
        Text('Data wali kelas tidak ditemukan', style: TextStyle(color: Colors.grey[500], fontSize: 16)),
      ]));
    }
    return RefreshIndicator(
      onRefresh: _fetchWaliKelas, color: AppColors.secondary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16), itemCount: _paginatedData.length,
        itemBuilder: (context, index) => _buildWaliKelasCard(_paginatedData[index]),
      ),
    );
  }

  Widget _buildWaliKelasCard(Map<String, dynamic> wk) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Material(color: Colors.transparent, child: InkWell(
        borderRadius: BorderRadius.circular(16), onTap: () => _showDetailModal(wk),
        child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header Row
          Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]), borderRadius: BorderRadius.circular(12)),
              child: Center(child: Text(wk['nama']?.isNotEmpty == true ? wk['nama'][0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(wk['nama'] ?? '-', style: const TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text('NIP: ${wk['nip'] ?? '-'}', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            ])),
            _buildJurusanBadge(wk['jurusan'] ?? ''),
          ]),
          const SizedBox(height: 12),
          Divider(color: Colors.grey[200], height: 1),
          const SizedBox(height: 12),
          // Action Buttons
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _buildActionButton(Icons.visibility, AppColors.secondary, () => _showDetailModal(wk)),
            const SizedBox(width: 8),
            _buildActionButton(Icons.edit, AppColors.accent1, () => _showEditModal(wk)),
            const SizedBox(width: 8),
            _buildActionButton(Icons.delete, Colors.red, () => _showDeleteConfirmation(wk)),
          ]),
        ])),
      )),
    );
  }

  Widget _buildJurusanBadge(String jurusan) {
    Color badgeColor;
    switch (jurusan.toUpperCase()) {
      case 'TEI': badgeColor = const Color(0xFF3b82f6); break;
      case 'TITL': badgeColor = const Color(0xFF8b5cf6); break;
      case 'TPM': badgeColor = const Color(0xFFf59e0b); break;
      case 'APL': badgeColor = AppColors.success; break;
      case 'DKV': badgeColor = const Color(0xFFec4899); break;
      default: badgeColor = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: badgeColor.withValues(alpha: 0.3))),
      child: Text(jurusan, style: TextStyle(color: badgeColor, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 18, color: color),
    ));
  }

  Widget _buildPagination() {
    final startIndex = (_currentPage - 1) * _itemsPerPage + 1;
    final endIndex = (_currentPage * _itemsPerPage).clamp(0, _filteredData.length);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFf1f5f9), width: 2))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('$startIndex - $endIndex dari ${_filteredData.length}', style: const TextStyle(color: Color(0xFF334155), fontSize: 12)),
        Row(children: [
          _buildPageButton('Prev', _currentPage > 1, () { setState(() => _currentPage--); }),
          const SizedBox(width: 8),
          ...List.generate(_totalPages.clamp(0, 5), (index) {
            final pageNum = index + 1;
            return Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: _buildPageButton('$pageNum', true, () => setState(() => _currentPage = pageNum), isActive: _currentPage == pageNum));
          }),
          const SizedBox(width: 8),
          _buildPageButton('Next', _currentPage < _totalPages, () { setState(() => _currentPage++); }),
        ]),
      ]),
    );
  }

  Widget _buildPageButton(String text, bool enabled, VoidCallback onPressed, {bool isActive = false}) {
    return GestureDetector(onTap: enabled ? onPressed : null, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: isActive ? const LinearGradient(colors: [AppColors.secondary, AppColors.tertiary]) : null,
        color: isActive ? null : (enabled ? Colors.grey[200] : Colors.grey[100]),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: isActive ? Colors.white : (enabled ? Colors.grey[700] : Colors.grey[400]), fontSize: 12, fontWeight: FontWeight.w600)),
    ));
  }
}
