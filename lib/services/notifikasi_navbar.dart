import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/api_config.dart';
import '../utils/app_colors.dart';

import '../screens/siswa/histori_konseling_siswa_screen.dart';
import '../screens/siswa/histori_pelanggaran_siswa_screen.dart';
import '../screens/OrangTua/histori_konseling_screen.dart';
import '../screens/OrangTua/histori_pelanggaran_screen.dart';

class NotifikasiNavbar extends StatefulWidget {
  final String userRole;

  const NotifikasiNavbar({super.key, required this.userRole});

  @override
  State<NotifikasiNavbar> createState() => _NotifikasiNavbarState();
}

class _NotifikasiNavbarState extends State<NotifikasiNavbar>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _lastRead;
  Timer? _pollingTimer;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    if (['siswa', 'orangtua', 'orang_tua', 'orang tua'].contains(widget.userRole.toLowerCase())) {
      _fetchNotifications();
      _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _fetchNotifications();
      });
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchNotifications() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataStr = prefs.getString('userData');
      final token = prefs.getString('authToken') ?? '';

      if (userDataStr == null) return;
      final userData = json.decode(userDataStr);
      final int penggunaId = userData['id_pengguna'];
      final role = widget.userRole.toLowerCase().replaceAll(' ', '_').replaceAll('orang_tua', 'orangtua');

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // 1. Get notifikasi_last_read
      final userRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/pengguna/$penggunaId'),
        headers: headers,
      );

      if (userRes.statusCode == 200) {
        final userResult = json.decode(userRes.body);
        _lastRead = userResult['data']?['notifikasi_last_read'];
      }

      // 2. Get siswa_id
      int? siswaId;
      if (role == 'siswa') {
        final res = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/siswa/pengguna/$penggunaId'),
          headers: headers,
        );
        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          siswaId = data['data']?['id_siswa'];
        }
      } else {
        final res = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/orang-tua/pengguna/$penggunaId'),
          headers: headers,
        );
        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          siswaId = data['data']?['siswa_id'];
        }
      }

      if (siswaId == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final List<Map<String, dynamic>> notifs = [];

      // 3. Get Bimbingan
      final bimbinganRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/bimbingan/siswa/$siswaId'),
        headers: headers,
      );
      if (bimbinganRes.statusCode == 200) {
        final bimbinganData = json.decode(bimbinganRes.body);
        final items = bimbinganData['data'] as List?;
        if (items != null) {
          for (var item in items) {
            final itemDate =
                item['updated_at'] ?? item['created_at'] ?? item['tanggal'];
            
            notifs.add({
              'id': 'bim_${item['id_bimbingan']}',
              'type': 'bimbingan',
              'title': 'Data Bimbingan Baru',
              'description': 'Bimbingan dengan ${item['nama_konselor']} (${item['jenis']})',
              'date': itemDate,
              'icon': Icons.info_outline,
              'color': AppColors.primary,
            });

            if (item['surat_home_visit'] != null) {
              notifs.add({
                'id': 'bim_doc_${item['id_bimbingan']}',
                'type': 'dokumen',
                'title': 'Surat Home Visit',
                'description': 'Surat Home Visit dari konselor telah tersedia',
                'date': itemDate,
                'icon': Icons.description_outlined,
                'color': AppColors.success,
              });
            }
          }
        }
      }

      // 4. Get Pelanggaran
      final pelanggaranRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/daftar-pelanggaran/siswa/$siswaId'),
        headers: headers,
      );
      if (pelanggaranRes.statusCode == 200) {
        final pelanggaranData = json.decode(pelanggaranRes.body);
        final items = pelanggaranData['data'] as List?;
        if (items != null) {
          for (var item in items) {
            final itemDate =
                item['updated_at'] ?? item['created_at'] ?? item['tanggal'];
            
            notifs.add({
              'id': 'pel_${item['id_daftar_pelanggaran']}',
              'type': 'pelanggaran',
              'title': 'Data Pelanggaran Baru',
              'description': 'Pelanggaran: ${item['pelanggaran']?['jenis_pelanggaran'] ?? 'Baru'}',
              'date': itemDate,
              'icon': Icons.warning_amber_rounded,
              'color': Colors.red,
            });

            if (item['surat_peringatan'] != null) {
              notifs.add({
                'id': 'pel_sp_${item['id_daftar_pelanggaran']}',
                'type': 'dokumen',
                'title': 'Surat Peringatan (SP)',
                'description': 'Dokumen Surat Peringatan telah diterbitkan',
                'date': itemDate,
                'icon': Icons.description_outlined,
                'color': Colors.orange,
              });
            }

            if (item['surat_undangan'] != null) {
              notifs.add({
                'id': 'pel_su_${item['id_daftar_pelanggaran']}',
                'type': 'dokumen',
                'title': 'Surat Panggilan Orang Tua',
                'description': 'Dokumen Surat Panggilan telah diterbitkan',
                'date': itemDate,
                'icon': Icons.description_outlined,
                'color': AppColors.secondary,
              });
            }
          }
        }
      }

      // Sort by date descending
      notifs.sort((a, b) {
        final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime.now();
        final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime.now();
        return dateB.compareTo(dateA);
      });

      final recentNotifs = notifs.take(20).toList();

      int unread = 0;
      if (_lastRead != null) {
        final lastReadDate = DateTime.tryParse(_lastRead!);
        if (lastReadDate != null) {
          unread = recentNotifs.where((n) {
            final nDate = DateTime.tryParse(n['date'] ?? '');
            return nDate != null && nDate.isAfter(lastReadDate);
          }).length;
        } else {
          unread = recentNotifs.length;
        }
      } else {
        unread = recentNotifs.length;
      }

      if (mounted) {
        setState(() {
          _notifications = recentNotifs;
          _unreadCount = unread;
          _isLoading = false;
        });

        if (unread > 0) {
          _animationController.forward(from: 0.0);
        }
      }
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead() async {
    if (_unreadCount == 0) return;

    // Reset badge segera (sinkron) agar langsung hilang saat dialog terbuka
    final now = DateTime.now().toIso8601String();
    setState(() {
      _unreadCount = 0;
      _lastRead = now;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataStr = prefs.getString('userData');
      final token = prefs.getString('authToken') ?? '';

      if (userDataStr == null) return;
      final userData = json.decode(userDataStr);
      final int penggunaId = userData['id_pengguna'];

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      await http.put(
        Uri.parse('${ApiConfig.baseUrl}/api/pengguna/$penggunaId/notifikasi-read'),
        headers: headers,
      );

      userData['notifikasi_last_read'] = now;
      await prefs.setString('userData', json.encode(userData));

    } catch (e) {
      debugPrint('Error updating notification status: $e');
    }
  }

  void _handleNotificationClick(Map<String, dynamic> notif) {
    Navigator.of(context).pop(); // Close dialog

    final role = widget.userRole.toLowerCase().replaceAll(' ', '_').replaceAll('orang_tua', 'orangtua');
    
    if (notif['type'] == 'bimbingan' || notif['id'].toString().startsWith('bim_')) {
      if (role == 'siswa') {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoriKonselingSiswaScreen()));
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoriKonselingScreen()));
      }
    } else {
      if (role == 'siswa') {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoriPelanggaranSiswaScreen()));
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoriPelanggaranScreen()));
      }
    }
  }

  void _showNotificationDialog() {
    _markAsRead();

    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          alignment: Alignment.topRight,
          insetPadding: const EdgeInsets.only(top: 80, right: 16, left: 16),
          child: Container(
            width: 350,
            constraints: const BoxConstraints(maxHeight: 500),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFf8fafc),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    border: Border(bottom: BorderSide(color: Color(0xFFf1f5f9))),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Notifikasi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1e293b),
                        ),
                      ),
                      if (_unreadCount > 0)
                        Row(
                          children: [
                            Icon(Icons.check, size: 14, color: AppColors.secondary),
                            const SizedBox(width: 4),
                            Text(
                              'Tandai dibaca',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondary,
                              ),
                            )
                          ],
                        )
                    ],
                  ),
                ),
                
                // List
                Flexible(
                  child: _isLoading && _notifications.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(
                            child: CircularProgressIndicator(color: AppColors.secondary),
                          ),
                        )
                      : _notifications.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFf8fafc),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.notifications_none, color: Color(0xFF94a3b8), size: 28),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Belum ada notifikasi baru',
                                    style: TextStyle(color: Color(0xFF64748b), fontSize: 14),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: _notifications.length,
                              itemBuilder: (context, index) {
                                final notif = _notifications[index];
                                final isUnread = _lastRead != null
                                    ? DateTime.parse(notif['date']).isAfter(DateTime.parse(_lastRead!))
                                    : true;
                                
                                return Material(
                                  color: isUnread ? const Color(0xFFf0fdfa) : Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _handleNotificationClick(notif),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        border: index < _notifications.length - 1
                                            ? const Border(bottom: BorderSide(color: Color(0xFFf1f5f9)))
                                            : null,
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (isUnread)
                                            Container(
                                              width: 4,
                                              height: 40,
                                              margin: const EdgeInsets.only(right: 12),
                                              decoration: BoxDecoration(
                                                color: AppColors.secondary,
                                                borderRadius: BorderRadius.circular(2),
                                              ),
                                            ),
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: (notif['color'] as Color).withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(notif['icon'], color: notif['color'], size: 20),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        notif['title'],
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                                                          color: const Color(0xFF1e293b),
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      _formatTimeAgo(notif['date']),
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: Color(0xFF64748b),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  notif['description'],
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xFF475569),
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
                
                // Footer
                if (_notifications.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFf8fafc),
                      border: Border(top: BorderSide(color: Color(0xFFf1f5f9))),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                    ),
                    child: Text(
                      'Menampilkan ${_notifications.length} notifikasi terbaru',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748b)),
                    ),
                  )
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTimeAgo(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          if (difference.inMinutes < 5) return 'Baru saja';
          return '${difference.inMinutes} mnt lalu';
        }
        return '${difference.inHours} jam lalu';
      } else if (difference.inDays == 1) {
        return 'Kemarin';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} hari lalu';
      } else {
        return '${date.day}/${date.month}';
      }
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _showNotificationDialog,
      child: Container(
        width: 45,
        height: 45,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.notifications_none, color: Colors.white, size: 24),
            if (_unreadCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      _unreadCount > 99 ? '99+' : _unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
