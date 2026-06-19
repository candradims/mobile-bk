import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../../../utils/api_config.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';

class LogAktivitasScreen extends StatefulWidget {
  const LogAktivitasScreen({super.key});

  @override
  State<LogAktivitasScreen> createState() => _LogAktivitasScreenState();
}

class _LogAktivitasScreenState extends State<LogAktivitasScreen> {
  List<dynamic> _logs = [];
  bool _isLoading = true;
  String _searchTerm = '';
  String _filterModul = '';
  String _filterJenis = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  Future<void> _fetchLogs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/log-aktivitas'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          setState(() {
            _logs = result['data'] ?? [];
            // Reset pagination when new data arrives
            _currentPage = 1;
          });
        }
      } else {
        debugPrint('Failed to load logs: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching logs: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleReset() {
    setState(() {
      _searchTerm = '';
      _filterModul = '';
      _filterJenis = '';
      _currentPage = 1;
    });
    _fetchLogs();
  }

  List<dynamic> get _filteredLogs {
    return _logs.where((log) {
      final keterangan = (log['keterangan'] ?? '').toString().toLowerCase();
      final pengguna = (log['pengguna']?['nama'] ?? '').toString().toLowerCase();
      final searchLower = _searchTerm.toLowerCase();
      
      final matchSearch = _searchTerm.isEmpty || 
                          keterangan.contains(searchLower) || 
                          pengguna.contains(searchLower);
                          
      final matchModul = _filterModul.isEmpty || log['modul'] == _filterModul;
      final matchJenis = _filterJenis.isEmpty || log['jenis_aktivitas'] == _filterJenis;

      return matchSearch && matchModul && matchJenis;
    }).toList();
  }

  List<String> get _uniqueModuls {
    final moduls = _logs.map((log) => log['modul']?.toString() ?? '').where((m) => m.isNotEmpty).toSet().toList();
    moduls.sort();
    return moduls;
  }

  List<String> get _uniqueJenis {
    final jenis = _logs.map((log) => log['jenis_aktivitas']?.toString() ?? '').where((j) => j.isNotEmpty).toSet().toList();
    jenis.sort();
    return jenis;
  }

  Map<String, dynamic> _getJenisBadgeColor(String? jenis) {
    switch (jenis?.toUpperCase()) {
      case 'CREATE':
        return {'bg': const Color(0xFFDCFCE7), 'text': const Color(0xFF166534), 'border': const Color(0xFFBBF7D0), 'icon': Icons.check_circle};
      case 'UPDATE':
        return {'bg': const Color(0xFFFEF9C3), 'text': const Color(0xFF854D0E), 'border': const Color(0xFFFEF08A), 'icon': Icons.warning_amber_rounded};
      case 'DELETE':
        return {'bg': const Color(0xFFFEE2E2), 'text': const Color(0xFF991B1B), 'border': const Color(0xFFFECACA), 'icon': Icons.cancel};
      case 'IMPORT':
        return {'bg': const Color(0xFFE0E7FF), 'text': const Color(0xFF3730A3), 'border': const Color(0xFFC7D2FE), 'icon': Icons.download};
      case 'UPLOAD':
        return {'bg': const Color(0xFFF3E8FF), 'text': const Color(0xFF6B21A8), 'border': const Color(0xFFE9D5FF), 'icon': Icons.upload};
      default:
        return {'bg': const Color(0xFFF1F5F9), 'text': const Color(0xFF475569), 'border': const Color(0xFFE2E8F0), 'icon': Icons.local_activity};
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredData = _filteredLogs;
    final totalPages = (filteredData.length / _itemsPerPage).ceil();
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = (startIndex + _itemsPerPage).clamp(0, filteredData.length);
    final currentData = filteredData.sublist(startIndex, endIndex);

    return MainLayoutWrapper(
      pageTitle: 'Log Aktivitas',
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.secondary),
                  )
                : currentData.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _fetchLogs,
                        color: AppColors.secondary,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: currentData.length + 1, // +1 for pagination
                          itemBuilder: (context, index) {
                            if (index == currentData.length) {
                              return totalPages > 1 
                                  ? _buildPagination(totalPages, filteredData.length)
                                  : const SizedBox(height: 24);
                            }
                            return _buildLogCard(currentData[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
              // Search Field
              TextField(
                onChanged: (value) => setState(() {
                  _searchTerm = value;
                  _currentPage = 1;
                }),
                decoration: InputDecoration(
                  hintText: 'Cari keterangan atau pengguna...',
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
              // Filters
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildDropdown(
                      value: _filterModul,
                      items: _uniqueModuls,
                      hint: 'Semua Modul',
                      onChanged: (val) => setState(() {
                        _filterModul = val ?? '';
                        _currentPage = 1;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _buildDropdown(
                      value: _filterJenis,
                      items: _uniqueJenis,
                      hint: 'Semua Aksi',
                      onChanged: (val) => setState(() {
                        _filterJenis = val ?? '';
                        _currentPage = 1;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _handleReset,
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
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required String hint,
    required Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFf8fafc),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFe2e8f0),
          width: 2,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value.isEmpty ? null : value,
          hint: Text(
            hint,
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: Colors.grey[400],
          ),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(
                hint,
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 13,
                ),
              ),
            ),
            ...items.map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(
                  item,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.5,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.info_outline, size: 40, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak Ada Data',
              style: TextStyle(
                color: Color(0xFF1E293B),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Belum ada riwayat aktivitas yang tercatat\natau cocok dengan pencarian.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final style = _getJenisBadgeColor(log['jenis_aktivitas'] as String?);
    final String keterangan = log['keterangan'] ?? '-';
    final String modul = log['modul'] ?? '';
    final String penggunaNama = log['pengguna']?['nama'] ?? 'Unknown User';
    final String avatarInitial = penggunaNama.isNotEmpty ? penggunaNama[0].toUpperCase() : 'U';
    
    // Format date
    String dateFormatted = '';
    String timeFormatted = '';
    if (log['created_at'] != null) {
      try {
        final DateTime dt = DateTime.parse(log['created_at']).toLocal();
        dateFormatted = DateFormat('dd MMM yyyy').format(dt);
        timeFormatted = DateFormat('HH:mm').format(dt);
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Badge and Time
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: style['bg'] as Color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: style['border'] as Color),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(style['icon'] as IconData, size: 12, color: style['text'] as Color),
                    const SizedBox(width: 4),
                    Text(
                      log['jenis_aktivitas'] ?? '-',
                      style: TextStyle(
                        color: style['text'] as Color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (dateFormatted.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      timeFormatted,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      dateFormatted,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          
          if (modul.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.folder_open, size: 14, color: Color(0xFF94A3B8)),
                const SizedBox(width: 4),
                Text(
                  modul,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
          
          const SizedBox(height: 12),
          
          // Keterangan
          Text(
            keterangan,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0xFFF1F5F9), height: 1),
          ),
          
          // Pengguna
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFFCBEBEA),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    avatarInitial,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  penggunaNama,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<String> _generatePageList(int currentPage, int totalPages) {
    if (totalPages <= 5) {
      return List.generate(totalPages, (i) => (i + 1).toString());
    }
    if (currentPage <= 3) {
      return ['1', '2', '3', '...', totalPages.toString()];
    }
    if (currentPage >= totalPages - 2) {
      return ['1', '...', (totalPages - 2).toString(), (totalPages - 1).toString(), totalPages.toString()];
    }
    return ['1', '...', currentPage.toString(), '...', totalPages.toString()];
  }

  Widget _buildPagination(int totalPages, int totalItems) {
    final startIndex = (_currentPage - 1) * _itemsPerPage + 1;
    final endIndex = (_currentPage * _itemsPerPage).clamp(0, totalItems);

    final pageItems = _generatePageList(_currentPage, totalPages);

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
            '$startIndex - $endIndex dari $totalItems',
            style: const TextStyle(color: Color(0xFF334155), fontSize: 12),
          ),
          Row(
            children: [
              _buildPageButton('Prev', _currentPage > 1, () {
                setState(() => _currentPage--);
              }),
              const SizedBox(width: 4),
              ...pageItems.map((item) {
                if (item == '...') {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text('...', style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.bold)),
                  );
                }
                final pageNum = int.parse(item);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _buildPageButton(
                    item,
                    true,
                    () => setState(() => _currentPage = pageNum),
                    isActive: _currentPage == pageNum,
                  ),
                );
              }),
              const SizedBox(width: 4),
              _buildPageButton('Next', _currentPage < totalPages, () {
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
