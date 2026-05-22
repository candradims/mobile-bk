import '../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/app_colors.dart';
import '../../widgets/main_layout.dart';

class DashboardOrangTuaScreen extends StatefulWidget {
  const DashboardOrangTuaScreen({super.key});

  @override
  State<DashboardOrangTuaScreen> createState() =>
      _DashboardOrangTuaScreenState();
}

class _DashboardOrangTuaScreenState extends State<DashboardOrangTuaScreen> {
  bool _isLoading = true;
  bool _noPelanggaran = false;

  // Child data
  Map<String, dynamic> _childData = {
    'nama': '-',
    'nis': '-',
    'jurusan': '-',
    'totalPoin': 0,
  };

  // Statistics
  final Map<String, dynamic> _stats = {
    'totalPelanggaran': 0,
    'pelanggaranBulanIni': 0,
    'bimbinganBulanIni': 0,
    'totalBimbingan': 0,
  };

  // Recent violations (last 5)
  List<Map<String, dynamic>> _recentViolations = [];

  // Recent counseling (last 5)
  List<Map<String, dynamic>> _recentCounseling = [];

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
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

  Future<void> _fetchDashboardData() async {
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

      // Get orang tua data by pengguna_id
      final orangTuaRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/orang-tua/pengguna/$penggunaId'),
        headers: headers,
      );

      dynamic orangTuaData;
      dynamic siswaData;
      int? siswaId;

      if (orangTuaRes.statusCode == 200) {
        final orangTuaResult = json.decode(orangTuaRes.body);
        orangTuaData = orangTuaResult['data'];
        siswaData = orangTuaData?['siswa'];
      }

      if (orangTuaData == null || siswaData == null) {
        debugPrint('Data orang tua/anak tidak ditemukan - menampilkan dashboard kosong');
        setState(() {
          _noPelanggaran = true;
          _isLoading = false;
        });
        return;
      }

      siswaId = siswaData['id_siswa'];

      setState(() {
        _childData = {
          'nama': siswaData['nama_siswa'] ?? '-',
          'nis': siswaData['nis'] ?? '-',
          'jurusan': siswaData['jurusan'] ?? '-',
          'totalPoin': 0,
        };
      });

      if (siswaId == null) {
        debugPrint('Siswa ID tidak ditemukan');
        setState(() => _isLoading = false);
        return;
      }

      // Fetch pelanggaran
      final pelanggaranRes = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/daftar-pelanggaran/siswa/$siswaId',
        ),
        headers: headers,
      );

      if (pelanggaranRes.statusCode == 200) {
        final pelanggaranResult = json.decode(pelanggaranRes.body);
        final pelanggaranData =
            pelanggaranResult['data'] as List<dynamic>? ?? [];

        // Calculate total poin
        int totalPoin = 0;
        for (var item in pelanggaranData) {
          totalPoin += (item['total_skor'] as int? ?? 0);
        }

        // Calculate violations this month
        final now = DateTime.now();
        int pelanggaranBulanIni =
            pelanggaranData.where((item) {
              try {
                final date = DateTime.parse(item['tanggal'] ?? '');
                return date.month == now.month && date.year == now.year;
              } catch (e) {
                return false;
              }
            }).length;

        // Get last 5 violations
        pelanggaranData.sort((a, b) {
          final dateA = DateTime.tryParse(a['tanggal'] ?? '') ?? DateTime(2000);
          final dateB = DateTime.tryParse(b['tanggal'] ?? '') ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });

        final recentViolations =
            pelanggaranData.take(5).map((item) {
              return {
                'tanggal': _formatDate(item['tanggal']),
                'kategori': item['pelanggaran']?['jenis_pelanggaran'] ?? '-',
                'poin': item['total_skor'] ?? 0,
              };
            }).toList();

        setState(() {
          _childData['totalPoin'] = totalPoin;
          _stats['totalPelanggaran'] = totalPoin;
          _stats['pelanggaranBulanIni'] = pelanggaranBulanIni;
          _recentViolations = List<Map<String, dynamic>>.from(recentViolations);
          _noPelanggaran = pelanggaranData.isEmpty;
        });
      }

      // Fetch bimbingan
      final bimbinganRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/bimbingan/siswa/$siswaId'),
        headers: headers,
      );

      if (bimbinganRes.statusCode == 200) {
        final bimbinganResult = json.decode(bimbinganRes.body);
        final bimbinganData = bimbinganResult['data'] as List<dynamic>? ?? [];

        // Calculate bimbingan this month
        final now = DateTime.now();
        int bimbinganBulanIni =
            bimbinganData.where((item) {
              try {
                final date = DateTime.parse(item['tanggal'] ?? '');
                return date.month == now.month && date.year == now.year;
              } catch (e) {
                return false;
              }
            }).length;

        // Get last 5 counseling
        bimbinganData.sort((a, b) {
          final dateA = DateTime.tryParse(a['tanggal'] ?? '') ?? DateTime(2000);
          final dateB = DateTime.tryParse(b['tanggal'] ?? '') ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });

        final recentCounseling =
            bimbinganData.take(5).map((item) {
              return {
                'tanggal': _formatDate(item['tanggal']),
                'jenis': item['jenis'] ?? '-',
                'topik': item['isi'] ?? '-',
                'konselor': item['nama_konselor'] ?? 'Guru BK',
              };
            }).toList();

        setState(() {
          _stats['totalBimbingan'] = bimbinganData.length;
          _stats['bimbinganBulanIni'] = bimbinganBulanIni;
          _recentCounseling = List<Map<String, dynamic>>.from(recentCounseling);
        });
      }
    } catch (e) {
      debugPrint('Error fetching dashboard data: $e');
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
                onRefresh: _fetchDashboardData,
                color: AppColors.secondary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Child Info Card
                      _buildChildInfoCard(),
                      const SizedBox(height: 20),

                      // Stats Cards
                      _buildStatsSection(),
                      const SizedBox(height: 16),

                      // No Violation Alert
                      if (_noPelanggaran) _buildNoPelanggaranBanner(),
                      if (_noPelanggaran) const SizedBox(height: 16),

                      // Recent Violations
                      _buildRecentViolationsCard(),
                      const SizedBox(height: 20),

                      // Recent Counseling
                      _buildRecentCounselingCard(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildNoPelanggaranBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFd1fae5), Color(0xFFa7f3d0)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6ee7b7), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10b981).withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF10b981), Color(0xFF34d399)],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat! 🎉',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065f46),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Anak Anda tidak tercatat memiliki pelanggaran. Pertahankan perilaku baik Anda!',
                  style: TextStyle(
                    fontSize: 12,
                    color: const Color(0xFF065f46).withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildInfoCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: AppColors.secondary, width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            const Text(
              'Informasi Anak',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 6),
            // Underline accent
            Container(
              height: 2.5,
              width: 48,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            // Info row
            Row(
              children: [
                // NAMA
                Expanded(
                  flex: 3,
                  child: _buildInfoColumn(
                    label: 'NAMA',
                    value: _childData['nama'] ?? '-',
                    valueStyle: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // NIS
                Expanded(
                  flex: 2,
                  child: _buildInfoColumn(
                    label: 'NIS',
                    value: _childData['nis'] ?? '-',
                    valueStyle: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // KELAS
                Expanded(
                  flex: 2,
                  child: _buildInfoColumn(
                    label: 'KELAS',
                    value: _childData['jurusan'] ?? '-',
                    valueStyle: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // STATUS
                Expanded(
                  flex: 2,
                  child: _buildInfoColumn(
                    label: 'STATUS',
                    value: 'Aktif',
                    valueStyle: const TextStyle(
                      color: AppColors.success,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn({
    required String label,
    required String value,
    required TextStyle valueStyle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: valueStyle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.warning_amber_rounded,
                label: 'Total Poin',
                value: '${_stats['totalPelanggaran']}',
                gradientColors: const [Color(0xFFef4444), Color(0xFFf87171)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.trending_up,
                label: 'Pelanggaran Bulan Ini',
                value: '${_stats['pelanggaranBulanIni']}',
                gradientColors: const [Color(0xFFf97316), Color(0xFFfb923c)],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.psychology,
                label: 'Bimbingan Bulan Ini',
                value: '${_stats['bimbinganBulanIni']}',
                gradientColors: const [AppColors.secondary, Color(0xFF00d4e0)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.book_outlined,
                label: 'Total Bimbingan',
                value: '${_stats['totalBimbingan']}',
                gradientColors: const [AppColors.tertiary, AppColors.accent1],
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 24),
            ],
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
    );
  }

  Widget _buildRecentViolationsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pelanggaran Anak',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 3,
                        width: 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFFef4444),
                          borderRadius: BorderRadius.circular(2),
                        ),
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
                    color: const Color(0xFFfef2f2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '5 Terakhir',
                    style: TextStyle(
                      color: Color(0xFFef4444),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_recentViolations.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 48,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tidak ada pelanggaran',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: _recentViolations.length,
              separatorBuilder:
                  (_, __) => Divider(color: Colors.grey[100], height: 1),
              itemBuilder: (context, index) {
                final item = _recentViolations[index];
                return _buildViolationItem(item);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildViolationItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['tanggal'],
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item['kategori'],
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFef4444),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${item['poin']} Poin',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCounselingCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Riwayat Bimbingan',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 3,
                        width: 60,
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(2),
                        ),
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
                    color: AppColors.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '5 Terakhir',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_recentCounseling.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.history, size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada riwayat bimbingan',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: _recentCounseling.length,
              separatorBuilder:
                  (_, __) => Divider(color: Colors.grey[100], height: 1),
              itemBuilder: (context, index) {
                final item = _recentCounseling[index];
                return _buildCounselingItem(item);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCounselingItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                item['tanggal'],
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Text(' • ', style: TextStyle(color: Colors.grey)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item['jenis'],
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item['topik'],
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            'Dengan: ${item['konselor']}',
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
