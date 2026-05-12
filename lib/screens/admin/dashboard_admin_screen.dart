import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  bool _isLoading = true;

  // Stats
  int _totalSiswa = 0;
  int _totalWaliMurid = 0;
  int _totalBimbingan = 0;
  int _totalPelanggaran = 0;

  // Top 4 Pelanggaran Siswa
  List<Map<String, dynamic>> _topPelanggaran = [];

  // Top 5 Pelanggaran Yang Sering Dilakukan
  List<Map<String, dynamic>> _pelanggaranTrend = [];

  // Top 5 Layanan Bimbingan
  List<Map<String, dynamic>> _layananBimbingan = [];

  // Chart Data (Statistik per Jurusan)
  List<Map<String, dynamic>> _chartData = [];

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

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Fetch all data in parallel
      final results = await Future.wait([
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/pengguna'),
          headers: headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/bimbingan'),
          headers: headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran'),
          headers: headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/top5'),
          headers: headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/bimbingan/top5'),
          headers: headers,
        ),
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/siswa'), headers: headers),
      ]);

      final penggunaRes = results[0];
      final bimbinganRes = results[1];
      final pelanggaranRes = results[2];
      final top5PelanggaranRes = results[3];
      final top5BimbinganRes = results[4];
      final siswaRes = results[5];

      // Count siswa and orang tua from pengguna
      int totalSiswa = 0;
      int totalWaliMurid = 0;

      if (penggunaRes.statusCode == 200) {
        final penggunaData = json.decode(penggunaRes.body);
        if (penggunaData['success'] == true && penggunaData['data'] != null) {
          for (var user in penggunaData['data']) {
            final role = (user['role'] ?? '').toString().toLowerCase();
            if (role == 'orang tua') totalWaliMurid++;
          }
        }
      }

      // Count bimbingan
      int totalBimbingan = 0;
      Map<String, Map<String, dynamic>> jurusanStats = {};

      if (bimbinganRes.statusCode == 200) {
        final bimbinganData = json.decode(bimbinganRes.body);
        if (bimbinganData['success'] == true && bimbinganData['data'] != null) {
          totalBimbingan = (bimbinganData['data'] as List).length;

          // Count bimbingan per jurusan
          for (var bimbingan in bimbinganData['data']) {
            final jurusan = bimbingan['siswa']?['jurusan'] ?? 'Tidak Diketahui';
            if (!jurusanStats.containsKey(jurusan)) {
              jurusanStats[jurusan] = {
                'name': jurusan,
                'Siswa': 0,
                'Bimbingan': 0,
              };
            }
            jurusanStats[jurusan]!['Bimbingan'] =
                (jurusanStats[jurusan]!['Bimbingan'] as int) + 1;
          }
        }
      }

      // Count pelanggaran and process top 4 siswa
      int totalPelanggaran = 0;
      List<Map<String, dynamic>> topPelanggaran = [];

      if (pelanggaranRes.statusCode == 200) {
        final pelanggaranData = json.decode(pelanggaranRes.body);
        if (pelanggaranData['success'] == true &&
            pelanggaranData['data'] != null) {
          final dataList = pelanggaranData['data'] as List;
          totalPelanggaran = dataList.length;

          // Group by siswa and sum total_skor
          Map<String, Map<String, dynamic>> siswaScores = {};
          for (var item in dataList) {
            final siswaId = item['siswa_id']?.toString() ?? '';
            final namaSiswa = item['siswa']?['nama_siswa'] ?? 'Unknown';
            final jurusan = item['siswa']?['jurusan'] ?? '-';
            final totalSkor = item['total_skor'] ?? 0;

            if (!siswaScores.containsKey(siswaId)) {
              siswaScores[siswaId] = {
                'siswaId': siswaId,
                'name': namaSiswa,
                'kelas': jurusan,
                'poin': 0,
              };
            }
            siswaScores[siswaId]!['poin'] =
                (siswaScores[siswaId]!['poin'] as int) + (totalSkor as int);
          }

          // Sort by poin descending, get top 4
          topPelanggaran =
              siswaScores.values.toList()..sort(
                (a, b) => (b['poin'] as int).compareTo(a['poin'] as int),
              );
          topPelanggaran = topPelanggaran.take(4).toList();
        }
      }

      // Process top 5 pelanggaran trend
      List<Map<String, dynamic>> pelanggaranTrend = [];
      if (top5PelanggaranRes.statusCode == 200) {
        final top5Data = json.decode(top5PelanggaranRes.body);
        if (top5Data['success'] == true && top5Data['data'] != null) {
          pelanggaranTrend =
              (top5Data['data'] as List)
                  .map(
                    (item) => {
                      'kategori': item['kategori'] ?? '-',
                      'count': item['count'] ?? 0,
                    },
                  )
                  .toList();
        }
      }

      // Process top 5 layanan bimbingan
      List<Map<String, dynamic>> layananBimbingan = [];
      if (top5BimbinganRes.statusCode == 200) {
        final top5Data = json.decode(top5BimbinganRes.body);
        if (top5Data['success'] == true && top5Data['data'] != null) {
          layananBimbingan =
              (top5Data['data'] as List)
                  .map(
                    (item) => {
                      'nama': item['nama'] ?? '-',
                      'count': item['count'] ?? 0,
                    },
                  )
                  .toList();
        }
      }

      // Process siswa per jurusan for chart and total siswa
      if (siswaRes.statusCode == 200) {
        final siswaData = json.decode(siswaRes.body);
        if (siswaData['success'] == true && siswaData['data'] != null) {
          final siswaList = siswaData['data'] as List;
          totalSiswa = siswaList.length;
          
          for (var siswa in siswaList) {
            final jurusan = siswa['jurusan'] ?? 'Tidak Diketahui';
            if (!jurusanStats.containsKey(jurusan)) {
              jurusanStats[jurusan] = {
                'name': jurusan,
                'Siswa': 0,
                'Bimbingan': 0,
              };
            }
            jurusanStats[jurusan]!['Siswa'] =
                (jurusanStats[jurusan]!['Siswa'] as int) + 1;
          }
        }
      }

      // Convert jurusanStats to list and sort
      final chartData =
          jurusanStats.values.toList()..sort(
            (a, b) => (a['name'] as String).compareTo(b['name'] as String),
          );

      setState(() {
        _totalSiswa = totalSiswa;
        _totalWaliMurid = totalWaliMurid;
        _totalBimbingan = totalBimbingan;
        _totalPelanggaran = totalPelanggaran;
        _topPelanggaran = topPelanggaran;
        _pelanggaranTrend = pelanggaranTrend;
        _layananBimbingan = layananBimbingan;
        _chartData = chartData;
      });
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Dashboard',
      child:
          _isLoading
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
                      // Stats Cards Grid
                      _buildStatsGrid(),
                      const SizedBox(height: 24),

                      // Top 4 Pelanggaran Siswa
                      _buildSectionCard(
                        title: 'Top 4 Pelanggaran Siswa',
                        child: _buildTopPelanggaranGrid(),
                      ),
                      const SizedBox(height: 24),

                      // Top 5 Pelanggaran Yang Sering Dilakukan
                      _buildSectionCard(
                        title: 'Top 5 Pelanggaran Yang Sering Dilakukan',
                        child: _buildPelanggaranTrendList(),
                      ),
                      const SizedBox(height: 24),

                      // Top 5 Layanan Bimbingan
                      _buildSectionCard(
                        title: 'Top 5 Layanan Bimbingan',
                        child: _buildLayananBimbinganList(),
                      ),
                      const SizedBox(height: 24),

                      // Statistik per Jurusan
                      _buildSectionCard(
                        title: 'Statistik per Jurusan',
                        child: _buildJurusanStats(),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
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
                icon: Icons.school,
                label: 'Total Siswa',
                value: '$_totalSiswa',
                gradientColors: [AppColors.secondary, const Color(0xFF00bfca)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.family_restroom,
                label: 'Wali Murid',
                value: '$_totalWaliMurid',
                gradientColors: [
                  const Color(0xFFffa500),
                  const Color(0xFFffb84d),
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
                icon: Icons.menu_book,
                label: 'Bimbingan',
                value: '$_totalBimbingan',
                gradientColors: [AppColors.tertiary, const Color(0xFF00a2b9)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.warning_amber_rounded,
                label: 'Pelanggaran',
                value: '$_totalPelanggaran',
                gradientColors: [
                  const Color(0xFFff4444),
                  const Color(0xFFff6b6b),
                ],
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
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, size: 44, color: Colors.white.withValues(alpha: 0.8)),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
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
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTopPelanggaranGrid() {
    if (_topPelanggaran.isEmpty) {
      return _buildEmptyState('Belum ada data pelanggaran');
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: _topPelanggaran.length,
      itemBuilder: (context, index) {
        final student = _topPelanggaran[index];
        return _buildStudentCard(
          name: student['name'] ?? '-',
          kelas: student['kelas'] ?? '-',
          poin: student['poin'] ?? 0,
        );
      },
    );
  }

  Widget _buildStudentCard({
    required String name,
    required String kelas,
    required int poin,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.secondary, AppColors.success],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            kelas,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$poin Poin',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPelanggaranTrendList() {
    if (_pelanggaranTrend.isEmpty) {
      return _buildEmptyState('Belum ada data trend pelanggaran');
    }

    final maxCount = _pelanggaranTrend
        .map((e) => (e['count'] as int?) ?? 0)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, double.maxFinite.toInt());

    return Column(
      children:
          _pelanggaranTrend.asMap().entries.map((entry) {
            final item = entry.value;
            return _buildHorizontalBarItem(
              label: item['kategori'] ?? '-',
              count: item['count'] ?? 0,
              maxCount: maxCount,
              barColors: [AppColors.secondary, const Color(0xFF00bfca)],
            );
          }).toList(),
    );
  }

  Widget _buildLayananBimbinganList() {
    if (_layananBimbingan.isEmpty) {
      return _buildEmptyState('Belum ada data layanan bimbingan');
    }

    final maxCount = _layananBimbingan
        .map((e) => (e['count'] as int?) ?? 0)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, double.maxFinite.toInt());

    return Column(
      children:
          _layananBimbingan.asMap().entries.map((entry) {
            final item = entry.value;
            return _buildHorizontalBarItem(
              label: item['nama'] ?? '-',
              count: item['count'] ?? 0,
              maxCount: maxCount,
              barColors: [AppColors.tertiary, AppColors.success],
            );
          }).toList(),
    );
  }

  Widget _buildHorizontalBarItem({
    required String label,
    required int count,
    required int maxCount,
    required List<Color> barColors,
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
                  color: barColors[0],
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
                    gradient: LinearGradient(colors: barColors),
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: barColors[0].withValues(alpha: 0.3),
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

  Widget _buildJurusanStats() {
    if (_chartData.isEmpty) {
      return _buildEmptyState('Belum ada data statistik jurusan');
    }

    return Column(
      children:
          _chartData.map((item) {
            final name = item['name'] ?? '-';
            final siswa = item['Siswa'] ?? 0;
            final bimbingan = item['Bimbingan'] ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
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
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatBar(
                          label: 'Siswa',
                          value: siswa,
                          color: AppColors.secondary,
                          maxValue: _getMaxSiswa(),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatBar(
                          label: 'Bimbingan',
                          value: bimbingan,
                          color: AppColors.accent1,
                          maxValue: _getMaxBimbingan(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  int _getMaxSiswa() {
    if (_chartData.isEmpty) return 1;
    return _chartData
        .map((e) => e['Siswa'] as int)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, double.maxFinite.toInt());
  }

  int _getMaxBimbingan() {
    if (_chartData.isEmpty) return 1;
    return _chartData
        .map((e) => e['Bimbingan'] as int)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, double.maxFinite.toInt());
  }

  Widget _buildStatBar({
    required String label,
    required int value,
    required Color color,
    required int maxValue,
  }) {
    final percentage = (value / maxValue).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percentage,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
