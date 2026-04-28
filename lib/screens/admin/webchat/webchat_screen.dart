import 'dart:async';
import '../../../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../utils/app_colors.dart';
import '../../../widgets/main_layout.dart';
import '../../../services/notification_service.dart';
import '../../../services/chat_polling_service.dart';
import 'chat_screen.dart';

class AdminWebchatScreen extends StatefulWidget {
  const AdminWebchatScreen({super.key});

  @override
  State<AdminWebchatScreen> createState() => _AdminWebchatScreenState();
}

class _AdminWebchatScreenState extends State<AdminWebchatScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NotificationService _notificationService = NotificationService();
  final ChatPollingService _pollingService = ChatPollingService();
  String _searchTerm = '';
  int _currentPage = 1;
  final int _itemsPerPage = 10;
  bool _isLoading = true;
  bool _isFirstLoad = true;
  Timer? _refreshTimer;

  List<Map<String, dynamic>> _pesanBelumDibaca = [];
  List<Map<String, dynamic>> _siswaData = [];
  Set<int> _previousUnreadSenders = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
    // Auto-refresh every 5 seconds for real-time feel
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchDataSilent();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Silent fetch without loading indicator (for polling)
  Future<void> _fetchDataSilent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';
      if (token.isEmpty) return;

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      final unreadRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/web-chat/unread'),
        headers: headers,
      );

      if (unreadRes.statusCode == 200) {
        final unreadData = json.decode(unreadRes.body);
        if (unreadData['success'] == true) {
          final List<dynamic> data = unreadData['data'] ?? [];

          Map<int, Map<String, dynamic>> grouped = {};
          for (var msg in data) {
            final senderId = msg['pengirim_id'];
            if (!grouped.containsKey(senderId)) {
              grouped[senderId] = {
                'id': senderId,
                'nama': msg['pengirim']?['nama'] ?? 'Unknown',
                'email': msg['pengirim']?['email'] ?? '',
                'profile': msg['pengirim']?['profile'],
                'pesan': msg['pesan'],
                'waktu': _formatTime(msg['created_at']),
                'count': 1,
              };
            } else {
              grouped[senderId]!['count'] =
                  (grouped[senderId]!['count'] as int) + 1;
            }
          }

          // Show notifications for new unread messages
          for (var entry in grouped.entries) {
            final senderId = entry.key;
            final senderData = entry.value;
            final previousCount =
                _previousUnreadSenders.contains(senderId)
                    ? _pesanBelumDibaca
                        .where((p) => p['id'] == senderId)
                        .fold<int>(
                          0,
                          (sum, p) => sum + ((p['count'] as int?) ?? 0),
                        )
                    : 0;
            final currentCount = senderData['count'] as int;

            if (currentCount > previousCount && !_isFirstLoad) {
              _notificationService.showChatNotification(
                senderId: senderId,
                senderName: senderData['nama'] ?? 'Unknown',
                message: senderData['pesan'] ?? 'Pesan baru',
              );
            }
          }

          _previousUnreadSenders = grouped.keys.toSet();
          _isFirstLoad = false;

          if (mounted) {
            setState(() {
              _pesanBelumDibaca = grouped.values.toList();
            });
            // Also update polling service badge
            _pollingService.forceRefresh();
          }
        }
      }
    } catch (e) {
      debugPrint('Error silent fetch: $e');
    }
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken') ?? '';

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Fetch partners and unread messages in parallel
      final responses = await Future.wait([
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/web-chat/partners'),
          headers: headers,
        ),
        http.get(
          Uri.parse('${ApiConfig.baseUrl}/api/web-chat/unread'),
          headers: headers,
        ),
      ]);

      final partnersRes = responses[0];
      final unreadRes = responses[1];

      if (partnersRes.statusCode == 200) {
        final partnersData = json.decode(partnersRes.body);
        if (partnersData['success'] == true) {
          final List<dynamic> data = partnersData['data'] ?? [];
          setState(() {
            _siswaData =
                data.map<Map<String, dynamic>>((user) {
                  return {
                    'id': user['id_pengguna'],
                    'nama': user['nama'] ?? 'Siswa',
                    'email': user['email'] ?? '',
                    'role': user['role'] ?? 'siswa',
                    'profile': user['profile'],
                    'jurusan': user['jurusan'] ?? '-',
                  };
                }).toList();
          });
        }
      }

      if (unreadRes.statusCode == 200) {
        final unreadData = json.decode(unreadRes.body);
        if (unreadData['success'] == true) {
          final List<dynamic> data = unreadData['data'] ?? [];

          // Group unread messages by sender
          Map<int, Map<String, dynamic>> grouped = {};
          for (var msg in data) {
            final senderId = msg['pengirim_id'];
            if (!grouped.containsKey(senderId)) {
              grouped[senderId] = {
                'id': senderId,
                'nama': msg['pengirim']?['nama'] ?? 'Unknown',
                'email': msg['pengirim']?['email'] ?? '',
                'profile': msg['pengirim']?['profile'],
                'pesan': msg['pesan'],
                'waktu': _formatTime(msg['created_at']),
                'count': 1,
              };
            } else {
              grouped[senderId]!['count'] =
                  (grouped[senderId]!['count'] as int) + 1;
            }
          }

          // Show notifications for new unread messages (not on first load)
          if (!_isFirstLoad) {
            for (var entry in grouped.entries) {
              final senderId = entry.key;
              final senderData = entry.value;

              // Check if this is a new sender with unread messages
              if (!_previousUnreadSenders.contains(senderId)) {
                _notificationService.showChatNotification(
                  senderId: senderId,
                  senderName: senderData['nama'] ?? 'Unknown',
                  message: senderData['pesan'] ?? 'Pesan baru',
                );
              }
            }
          }

          // Update previous unread senders
          _previousUnreadSenders = grouped.keys.toSet();
          _isFirstLoad = false;

          setState(() {
            _pesanBelumDibaca = grouped.values.toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _formatTime(String? dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString).toLocal();
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  String _getInitials(String name) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return '?';
    final names = cleanName.split(RegExp(r'\s+'));
    if (names.length == 1) return names[0][0].toUpperCase();
    return '${names.first[0]}${names.last[0]}'.toUpperCase();
  }

  void _openChat(Map<String, dynamic> siswa) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                AdminChatScreen(siswa: siswa, onMessageSent: _fetchData),
      ),
    ).then((_) => _fetchData());
  }

  List<Map<String, dynamic>> get _filteredSiswa {
    return _siswaData.where((siswa) {
      return siswa['nama'].toString().toLowerCase().contains(
        _searchTerm.toLowerCase(),
      );
    }).toList();
  }

  int get _totalPages =>
      (_filteredSiswa.length / _itemsPerPage)
          .ceil()
          .clamp(1, double.infinity)
          .toInt();

  List<Map<String, dynamic>> get _currentPageData {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    return _filteredSiswa.skip(startIndex).take(_itemsPerPage).toList();
  }

  @override
  Widget build(BuildContext context) {
    return MainLayoutWrapper(
      pageTitle: 'Chat',
      child: RefreshIndicator(
        onRefresh: _fetchData,
        color: AppColors.secondary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Statistics Cards
              Padding(
                padding: const EdgeInsets.all(16),
                child: _buildStatisticsCards(),
              ),

              // Pesan Belum Dibaca Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildUnreadMessagesSection(),
              ),

              const SizedBox(height: 16),

              // Daftar Siswa Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildSiswaListSection(),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticsCards() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.mail_outline,
            label: 'PESAN BELUM DIBACA',
            value: '${_pesanBelumDibaca.length}',
            gradientColors: [AppColors.secondary, AppColors.tertiary],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.people_outline,
            label: 'TOTAL SISWA',
            value: '${_siswaData.length}',
            gradientColors: [AppColors.success, const Color(0xFF16a34a)],
          ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFf1f5f9), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: gradientColors),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: gradientColors[0].withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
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
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnreadMessagesSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.mail, color: AppColors.secondary, size: 24),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Pesan Belum Dibaca',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_pesanBelumDibaca.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFef4444),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_pesanBelumDibaca.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey[200]),

          // Content
          _isLoading
              ? const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.secondary),
                ),
              )
              : _pesanBelumDibaca.isEmpty
              ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.mark_email_read,
                        size: 48,
                        color: Colors.grey[300],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada pesan belum dibaca',
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
              : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pesanBelumDibaca.length,
                separatorBuilder:
                    (_, __) => Divider(height: 1, color: Colors.grey[100]),
                itemBuilder: (context, index) {
                  final pesan = _pesanBelumDibaca[index];
                  return _buildUnreadMessageItem(pesan);
                },
              ),
        ],
      ),
    );
  }

  Widget _buildUnreadMessageItem(Map<String, dynamic> pesan) {
    return InkWell(
      onTap: () => _openChat(pesan),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Avatar
            _buildAvatar(pesan['profile'], pesan['nama'], size: 48),
            const SizedBox(width: 14),

            // Name & message count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pesan['nama'] ?? 'Unknown',
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFef4444),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${pesan['count']} pesan',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Chat button
            GestureDetector(
              onTap: () => _openChat(pesan),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, AppColors.tertiary],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      color: Colors.white,
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Balas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSiswaListSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.people,
                      color: AppColors.success,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Daftar Siswa',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Search field
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchTerm = value;
                      _currentPage = 1;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari Siswa...',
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
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey[200]),

          // Siswa List
          _isLoading
              ? const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.secondary),
                ),
              )
              : _currentPageData.isEmpty
              ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.person_off, size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada siswa ditemukan',
                        style: TextStyle(color: Colors.grey[500], fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
              : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _currentPageData.length,
                separatorBuilder:
                    (_, __) => Divider(height: 1, color: Colors.grey[100]),
                itemBuilder: (context, index) {
                  final siswa = _currentPageData[index];
                  return _buildSiswaItem(siswa);
                },
              ),

          // Pagination
          if (!_isLoading && _filteredSiswa.isNotEmpty) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildSiswaItem(Map<String, dynamic> siswa) {
    return InkWell(
      onTap: () => _openChat(siswa),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Avatar
            _buildAvatar(siswa['profile'], siswa['nama'], size: 48),
            const SizedBox(width: 14),

            // Name & email
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    siswa['nama'] ?? 'Siswa',
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    siswa['email'] ?? '',
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 13,
                        color: AppColors.secondary.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          siswa['jurusan'] ?? '-',
                          style: TextStyle(
                            color: AppColors.secondary.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Chat button
            GestureDetector(
              onTap: () => _openChat(siswa),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, AppColors.tertiary],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      color: Colors.white,
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Chat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String? profile, String name, {double size = 48}) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            AppColors.secondary,
            AppColors.success,
            AppColors.tertiary,
            AppColors.secondary,
          ],
        ),
      ),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        child:
            profile != null && profile.isNotEmpty
                ? ClipOval(
                  child: Image.network(
                    ApiConfig.fixUrl(profile),
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, __, ___) => _buildInitialsAvatar(name, size - 4),
                  ),
                )
                : _buildInitialsAvatar(name, size - 4),
      ),
    );
  }

  Widget _buildInitialsAvatar(String name, double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.tertiary],
        ),
      ),
      child: Center(
        child: Text(
          _getInitials(name),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.35,
          ),
        ),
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
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 1)),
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
              _buildPageButton(
                icon: Icons.chevron_left,
                enabled: _currentPage > 1,
                onPressed: () => setState(() => _currentPage--),
              ),
              const SizedBox(width: 8),
              ...List.generate(_totalPages.clamp(0, 5), (index) {
                final pageNum = index + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GestureDetector(
                    onTap: () => setState(() => _currentPage = pageNum),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient:
                            _currentPage == pageNum
                                ? const LinearGradient(
                                  colors: [
                                    AppColors.secondary,
                                    AppColors.tertiary,
                                  ],
                                )
                                : null,
                        color:
                            _currentPage == pageNum ? null : Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '$pageNum',
                          style: TextStyle(
                            color:
                                _currentPage == pageNum
                                    ? Colors.white
                                    : Colors.grey[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 8),
              _buildPageButton(
                icon: Icons.chevron_right,
                enabled: _currentPage < _totalPages,
                onPressed: () => setState(() => _currentPage++),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPageButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? Colors.grey[200] : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? Colors.grey[700] : Colors.grey[400],
        ),
      ),
    );
  }
}
