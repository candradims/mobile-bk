import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class DashboardWalikelasScreen extends StatefulWidget {
  const DashboardWalikelasScreen({super.key});

  @override
  State<DashboardWalikelasScreen> createState() => _DashboardWalikelasScreenState();
}

class _DashboardWalikelasScreenState extends State<DashboardWalikelasScreen> {
  bool _isLoading = true;

  Map<String, dynamic> _waliInfo = {'nama': '-', 'jurusan': '-'};
  Map<String, dynamic> _stats = {
    'totalSiswa': 0,
    'siswaBermasalah': 0,
    'totalBimbingan': 0,
    'totalPelanggaran': 0,
  };

  List<Map<String, dynamic>> _topPelanggaran = [];
  List<Map<String, dynamic>> _topBimbingan = [];
  List<Map<String, dynamic>> _violationCategories = [];
  List<Map<String, dynamic>> _counselingCategories = [];

  final List<Color> _pieColors = [
    AppColors.secondary,
    AppColors.tertiary,
    AppColors.accent1,
    AppColors.accent2,
    AppColors.success,
  ];

  final List<Color> _violationPieColors = [
    const Color(0xFFff4444),
    const Color(0xFFff7043),
    const Color(0xFFff8f00),
    const Color(0xFFe53935),
    const Color(0xFFc62828),
    const Color(0xFFbf360c),
  ];

  @override
  void initState() {
    super.initState();
    _fetchDashboardStats();
  }

  Future<void> _fetchDashboardStats() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      final userDataString = prefs.getString('userData') ?? '{}';
      final userData = json.decode(userDataString);

      final String jurusan = userData['jurusan'] ?? '-';
      final String nama = userData['nama'] ?? '-';

      setState(() {
        _waliInfo = {'nama': nama, 'jurusan': jurusan};
      });

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/wali-kelas/dashboard-stats'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final dashboardData = data['data'];

          setState(() {
            _stats = dashboardData['stats'] ?? _stats;
            _topPelanggaran = List<Map<String, dynamic>>.from(dashboardData['top5Siswa'] ?? []);
            _topBimbingan = List<Map<String, dynamic>>.from(dashboardData['top5SiswaBimbingan'] ?? []);
            _violationCategories = List<Map<String, dynamic>>.from(dashboardData['violationCategories'] ?? []);
            _counselingCategories = List<Map<String, dynamic>>.from(dashboardData['counselingCategories'] ?? []);
          });
        }
      } else {
        debugPrint('Dashboard stats error: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Dashboard',
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary),
            )
          : RefreshIndicator(
              onRefresh: _fetchDashboardStats,
              color: AppColors.secondary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Informasi Wali Kelas Card
                    _buildWaliKelasInfo(),
                    const SizedBox(height: 16),

                    // No Violations Alert
                    if (_stats['totalPelanggaran'] == 0 && _stats['totalSiswa'] > 0)
                      _buildNoViolationsAlert(),

                    // Stats Cards Grid
                    _buildStatsGrid(),
                    const SizedBox(height: 24),

                    // Lists Grid (Top 5 Siswa Melanggar & Kategori Bimbingan List)
                    _buildSectionCard(
                      title: 'Top 5 Siswa Melanggar',
                      titleColor: const Color(0xFFff4444),
                      child: _buildTopPelanggaranList(),
                    ),
                    const SizedBox(height: 24),

                    // Top 5 Siswa dengan Bimbingan Terbanyak
                    _buildSectionCard(
                      title: 'Top 5 Siswa dengan Bimbingan Terbanyak',
                      titleColor: const Color(0xFF00bfca), // Matching the cyan pill color
                      child: _buildTopBimbinganList(),
                    ),
                    const SizedBox(height: 24),

                    // Chart: Kategori Jenis Pelanggaran
                    _buildSectionCard(
                      title: 'Kategori Jenis Pelanggaran',
                      titleColor: const Color(0xFFff4444),
                      child: _buildHorizontalBarList(
                        _violationCategories,
                        _violationPieColors,
                        emptyMessage: 'Belum ada data pelanggaran',
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Chart: Kategori Bimbingan
                    _buildSectionCard(
                      title: 'Kategori Bimbingan',
                      titleColor: AppColors.secondary,
                      child: _buildHorizontalBarList(
                        _counselingCategories,
                        _pieColors,
                        emptyMessage: 'Belum ada data bimbingan',
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildWaliKelasInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Wali Kelas',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 3,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NAMA WALI KELAS',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      _waliInfo['nama'] ?? '-',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'KELAS / JURUSAN',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      _waliInfo['jurusan'] ?? '-',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL SISWA',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      '${_stats['totalSiswa']} Siswa',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STATUS',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Text(
                      'Aktif',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoViolationsAlert() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFecfdf5), Color(0xFFd1fae5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF6ee7b7), width: 2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10b981).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF10b981), Color(0xFF34d399)],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kelas Kondusif! 🎉',
                  style: TextStyle(
                    color: Color(0xFF065f46),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Tidak ada catatan pelanggaran untuk siswa di kelas ${_waliInfo['jurusan']}.',
                  style: const TextStyle(
                    color: Color(0xFF047857),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.people,
                label: 'Total Siswa',
                value: '${_stats['totalSiswa']}',
                gradientColors: [AppColors.tertiary, const Color(0xFF00a2b9)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.trending_up,
                label: 'Siswa Melanggar',
                value: '${_stats['siswaBermasalah']}',
                gradientColors: [
                  const Color(0xFFff4444),
                  const Color(0xFFff6b6b),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.warning_amber_rounded,
                label: 'Pelanggaran',
                value: '${_stats['totalPelanggaran']}',
                gradientColors: [
                  const Color(0xFFffa500),
                  const Color(0xFFffb84d),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.menu_book,
                label: 'Total Bimbingan',
                value: '${_stats['totalBimbingan']}',
                gradientColors: [AppColors.secondary, const Color(0xFF00bfca)],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required List<Color> gradientColors,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withValues(alpha: 0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, size: 36, color: Colors.white.withValues(alpha: 0.8)),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required Widget child,
    Color titleColor = AppColors.primary,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 3,
            width: double.infinity,
            decoration: BoxDecoration(
              color: titleColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTopBimbinganList() {
    if (_topBimbingan.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Belum ada data siswa bimbingan',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _topBimbingan.length,
      itemBuilder: (context, index) {
        final item = _topBimbingan[index];
        final name = item['namaSiswa']?.toString() ?? 'Unknown';
        
        // Colors for rank badges
        Color rankBgColor;
        Color rankTextColor;
        if (index == 0) {
          rankBgColor = const Color(0xFFe0f2fe);
          rankTextColor = const Color(0xFF0284c7);
        } else if (index == 1) {
          rankBgColor = const Color(0xFFf0fdfa);
          rankTextColor = const Color(0xFF0d9488);
        } else if (index == 2) {
          rankBgColor = const Color(0xFFecfccb);
          rankTextColor = const Color(0xFF65a30d);
        } else {
          rankBgColor = const Color(0xFFf1f5f9);
          rankTextColor = const Color(0xFF475569);
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFf8fafc),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFe2e8f0), width: 1),
          ),
          child: Row(
            children: [
              // Rank number badge
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: rankBgColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: rankTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // Student Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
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
                      'NIS: ${item['nis']}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              
              // Bimbingan Count Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF00bfca), // Teal color
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${item['jumlahBimbingan']} kali',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopPelanggaranList() {
    if (_topPelanggaran.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Belum ada siswa yang melanggar',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _topPelanggaran.length,
      itemBuilder: (context, index) {
        final item = _topPelanggaran[index];
        
        // Colors for rank badges
        Color rankBgColor;
        Color rankTextColor;
        if (index == 0) {
          rankBgColor = const Color(0xFFfef2f2);
          rankTextColor = const Color(0xFFdc2626);
        } else if (index == 1) {
          rankBgColor = const Color(0xFFfff7ed);
          rankTextColor = const Color(0xFFea580c);
        } else if (index == 2) {
          rankBgColor = const Color(0xFFfffbeb);
          rankTextColor = const Color(0xFFd97706);
        } else {
          rankBgColor = const Color(0xFFf1f5f9);
          rankTextColor = const Color(0xFF475569);
        }

        final name = item['namaSiswa']?.toString() ?? 'Unknown';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFf8fafc),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFe2e8f0), width: 1),
          ),
          child: Row(
            children: [
              // Rank number badge
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: rankBgColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: rankTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // Student Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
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
                      'NIS: ${item['nis']}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              
              // Points Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFfee2e2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFfecaca), width: 1),
                ),
                child: Text(
                  '${item['totalSkor']} Poin',
                  style: const TextStyle(
                    color: Color(0xFFdc2626),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHorizontalBarList(
    List<Map<String, dynamic>> data,
    List<Color> colorPalette,
    {required String emptyMessage}
  ) {
    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            emptyMessage,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
      );
    }

    final maxCount = data
        .map((e) => double.tryParse(e['count'].toString())?.toInt() ?? 0)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, 9999);

    return Column(
      children: data.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final count = double.tryParse(item['count'].toString())?.toInt() ?? 0;
        final color = colorPalette[index % colorPalette.length];

        return _buildHorizontalBarItem(
          label: item['name']?.toString() ?? '-',
          count: count,
          maxCount: maxCount,
          barColor: color,
        );
      }).toList(),
    );
  }

  Widget _buildHorizontalBarItem({
    required String label,
    required int count,
    required int maxCount,
    required Color barColor,
  }) {
    final percentage = (count / maxCount).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: TextStyle(
                  color: barColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Stack(
            children: [
              // Background bar
              Container(
                height: 10,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              // Filled bar
              FractionallySizedBox(
                widthFactor: percentage,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: barColor.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
