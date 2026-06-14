import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../models/menu_item.dart';
import '../routes/app_routes.dart';
import '../services/chat_polling_service.dart';

class Sidebar extends StatefulWidget {
  final String userRole;
  final VoidCallback? onLogout;

  // Static offset to preserve scroll position across different page views
  static double sharedScrollOffset = 0.0;

  const Sidebar({super.key, required this.userRole, this.onLogout});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  String _currentPath = '';
  final ChatPollingService _pollingService = ChatPollingService();
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(initialScrollOffset: Sidebar.sharedScrollOffset);
    _scrollController.addListener(() {
      Sidebar.sharedScrollOffset = _scrollController.offset;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route.settings.name != null) {
      // Handle base vs nested route matching if needed, but strict equal is a good start
      _currentPath = route.settings.name!;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Menu items untuk admin
  List<MenuItem> get _adminMenuItems => const [
    MenuItem(
      title: "Dashboard",
      path: "/admin/dashboard",
      icon: Icons.dashboard,
      color: AppColors.secondary,
    ),
    MenuItem(
      title: "Data Pengguna",
      path: "/admin/data-pengguna",
      icon: Icons.people,
      color: AppColors.secondary,
    ),
    MenuItem(
      title: "Data Wali Kelas",
      path: "/admin/data-walikelas",
      icon: Icons.supervisor_account,
      color: AppColors.tertiary,
    ),
    MenuItem(
      title: "Data Siswa",
      path: "/admin/data-siswa",
      icon: Icons.school,
      color: AppColors.tertiary,
    ),
    MenuItem(
      title: "Data Orang Tua",
      path: "/admin/data-orangtua",
      icon: Icons.family_restroom,
      color: AppColors.accent1,
    ),
    MenuItem(
      title: "Data Master Pelanggaran",
      path: "/admin/data-pelanggaran",
      icon: Icons.gavel,
      color: AppColors.accent2,
    ),
    MenuItem(
      title: "Data Bimbingan",
      path: "/admin/data-bimbingan",
      icon: Icons.support_agent,
      color: AppColors.accent1,
    ),
    MenuItem(
      title: "Daftar Pelanggaran",
      path: "/admin/daftar-pelanggaran",
      icon: Icons.list_alt,
      color: AppColors.accent2,
    ),
    MenuItem(
      title: "Laporan Bimbingan Konseling",
      path: "/admin/laporan-bk",
      icon: Icons.description,
      color: AppColors.accent1,
    ),
    MenuItem(
      title: "Laporan Pelanggaran",
      path: "/admin/laporan-pelanggaran",
      icon: Icons.description,
      color: AppColors.accent2,
    ),
    MenuItem(
      title: "Chat",
      path: "/admin/webchat",
      icon: Icons.chat,
      color: AppColors.success,
    ),
    MenuItem(
      title: "Log Aktivitas",
      path: "/admin/log-aktivitas",
      icon: Icons.history_edu,
      color: AppColors.tertiary,
    ),
  ];

  // Menu items untuk siswa
  List<MenuItem> get _siswaMenuItems => const [
    MenuItem(
      title: "Dashboard",
      path: "/siswa/dashboard",
      icon: Icons.dashboard,
      color: AppColors.secondary,
    ),
    MenuItem(
      title: "Histori Pelanggaran",
      path: "/siswa/pelanggaran",
      icon: Icons.history,
      color: AppColors.tertiary,
    ),
    MenuItem(
      title: "Histori Bimbingan",
      path: "/siswa/konseling",
      icon: Icons.support_agent,
      color: AppColors.success,
    ),
    MenuItem(
      title: "Chat",
      path: "/siswa/webchat",
      icon: Icons.chat,
      color: AppColors.success,
    ),
  ];

  // Menu items untuk orang tua
  List<MenuItem> get _orangTuaMenuItems => const [
    MenuItem(
      title: "Dashboard",
      path: "/orangtua/dashboard",
      icon: Icons.dashboard,
      color: AppColors.secondary,
    ),
    MenuItem(
      title: "Histori Pelanggaran",
      path: "/orangtua/pelanggaran",
      icon: Icons.history,
      color: AppColors.tertiary,
    ),
    MenuItem(
      title: "Histori Bimbingan",
      path: "/orangtua/konseling",
      icon: Icons.support_agent,
      color: AppColors.success,
    ),
  ];

  List<MenuItem> get _walikelasMenuItems => const [
    MenuItem(
      title: "Dashboard",
      path: "/walikelas/dashboard",
      icon: Icons.dashboard,
      color: AppColors.secondary,
    ),
    MenuItem(
      title: "Riwayat Pelanggaran",
      path: "/walikelas/pelanggaran",
      icon: Icons.history,
      color: AppColors.tertiary,
    ),
    MenuItem(
      title: "Riwayat Bimbingan",
      path: "/walikelas/bimbingan",
      icon: Icons.support_agent,
      color: AppColors.success,
    ),
  ];

  List<MenuItem> get _menuItems {
    // Normalize role: lowercase and replace spaces with underscores
    final normalizedRole = widget.userRole.toLowerCase().replaceAll(' ', '_');
    switch (normalizedRole) {
      case 'siswa':
        return _siswaMenuItems;
      case 'orang_tua':
      case 'orangtua':
        return _orangTuaMenuItems;
      case 'wali_kelas':
        return _walikelasMenuItems;
      case 'guru_bk':
      default:
        return _adminMenuItems;
    }
  }

  bool _isActive(String path) => _currentPath == path;

  void _navigateToPath(String path) {
    if (_currentPath == path) return; // Prevent unnecessary re-navigation to the same path
    setState(() {
      _currentPath = path;
    });
    Navigator.pushReplacementNamed(context, path);
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.darker.withValues(alpha: 0.95),
                  AppColors.primary.withValues(alpha: 0.95),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.secondary.withValues(alpha: 0.3),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.4),
                  blurRadius: 40,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.secondary, AppColors.success],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.logout,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Konfirmasi Logout',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Apakah Anda yakin ingin keluar?',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        child: const Text(
                          'Batal',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Sidebar.sharedScrollOffset = 0.0;
                          ChatPollingService().reset();
                          widget.onLogout?.call();
                          Navigator.pushReplacementNamed(
                            context,
                            AppRoutes.login,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Logout',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primary,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _pollingService,
          builder: (context, _) {
            final items = _menuItems;
            return Center(
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    for (int index = 0; index < items.length; index++) ...[
                      SizedBox(
                        width: 72,
                        child: _buildMenuItem(items[index], index),
                      ),
                      if (index < items.length) const SizedBox(width: 8),
                    ],
                    // Logout button at the end
                    SizedBox(
                      width: 72,
                      child: _buildLogoutMenuItem(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }


  Widget _buildMenuItem(MenuItem item, int index) {
    final isActive = _isActive(item.path);

    return GestureDetector(
      onTap: () => _navigateToPath(item.path),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with optional badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFFcceee0) // Match the reference light green highlight pill
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    item.icon,
                    size: 24,
                    color: isActive
                        ? AppColors.primary // Dark green/blue primary color for active icon
                        : Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                // Badge for Web Chat
                if (item.path.contains('webchat') &&
                    _pollingService.totalUnreadCount > 0)
                  Positioned(
                    right: 4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _pollingService.totalUnreadCount > 99
                            ? '99+'
                            : '${_pollingService.totalUnreadCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            // Label
            Text(
              item.title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                color: isActive
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutMenuItem() {
    return GestureDetector(
      onTap: _showLogoutDialog,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Icon(
                Icons.logout,
                size: 24,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Logout',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
