import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'sidebar.dart';
import 'navbar.dart';
import '../utils/api_config.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';

class MainLayout extends StatefulWidget {
  final Widget child;
  final String pageTitle;

  const MainLayout({
    super.key,
    required this.child,
    this.pageTitle = 'Dashboard',
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  String _userRole = 'Guru BK';
  String _userName = 'User';
  String _userEmail = '';
  String? _userProfile;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');

    if (userDataString != null) {
      try {
        final userData = json.decode(userDataString);
        setState(() {
          _userName = userData['nama'] ?? userData['email'] ?? 'User';
          _userEmail = userData['email'] ?? '';
          _userRole = userData['role'] ?? 'Guru BK';
          final profileUrl = ApiConfig.fixUrl(userData['profile']);
          _userProfile = profileUrl.isNotEmpty ? profileUrl : null;
        });
      } catch (e) {
        debugPrint('Error parsing user data: $e');
      }
    }
  }



  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userData');
    await prefs.remove('authToken');
  }

  void _navigateToProfile() {
    final normalizedRole = _userRole.toLowerCase().replaceAll(' ', '_');
    if (normalizedRole == 'wali_kelas') return;
    Navigator.pushNamed(context, '/profile');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 768;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        if (widget.pageTitle.toLowerCase() == 'dashboard') {
          SystemNavigator.pop();
        } else {
          final normalizedRole = _userRole.toLowerCase().replaceAll(' ', '_');
          String dashboardRoute;
          switch (normalizedRole) {
            case 'siswa':
              dashboardRoute = AppRoutes.siswaDashboard;
              break;
            case 'orang_tua':
            case 'orangtua':
              dashboardRoute = AppRoutes.orangtuaDashboard;
              break;
            case 'wali_kelas':
              dashboardRoute = AppRoutes.walikelasDashboard;
              break;
            case 'guru_bk':
            default:
              dashboardRoute = AppRoutes.adminDashboard;
              break;
          }
          Navigator.pushReplacementNamed(context, dashboardRoute);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFe7f3f5),
        body: Column(
          children: [
            // Navbar
            Builder(
              builder: (scaffoldContext) => Navbar(
                pageTitle: widget.pageTitle,
                userName: _userName,
                userEmail: _userEmail,
                userRole: _userRole,
                userProfile: _userProfile,
                onProfileTap: _navigateToProfile,
              ),
            ),

            // Content
            Expanded(
              child: Container(
                color: const Color(0xFFe7f3f5),
                padding: EdgeInsets.all(isSmallScreen ? 12 : 24),
                child: widget.child,
              ),
            ),

            // Bottom Navigation Bar
            Sidebar(userRole: _userRole, onLogout: _handleLogout),
          ],
        ),
      ),
    );
  }
}

// Wrapper untuk menggunakan MainLayout dengan Builder untuk Scaffold.of
class MainLayoutWrapper extends StatelessWidget {
  final Widget child;
  final String pageTitle;

  const MainLayoutWrapper({
    super.key,
    required this.child,
    this.pageTitle = 'Dashboard',
  });

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder:
          (context) => _MainLayoutContent(pageTitle: pageTitle, child: child),
    );
  }
}

class _MainLayoutContent extends StatefulWidget {
  final Widget child;
  final String pageTitle;

  const _MainLayoutContent({required this.child, required this.pageTitle});

  @override
  State<_MainLayoutContent> createState() => _MainLayoutContentState();
}

class _MainLayoutContentState extends State<_MainLayoutContent> {
  String _userRole = 'Guru BK';
  String _userName = 'User';
  String _userEmail = '';
  String? _userProfile;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');

    if (userDataString != null) {
      try {
        final userData = json.decode(userDataString);
        setState(() {
          _userName = userData['nama'] ?? userData['email'] ?? 'User';
          _userEmail = userData['email'] ?? '';
          _userRole = userData['role'] ?? 'Guru BK';
          final profileUrl = ApiConfig.fixUrl(userData['profile']);
          _userProfile = profileUrl.isNotEmpty ? profileUrl : null;
        });
      } catch (e) {
        debugPrint('Error parsing user data: $e');
      }
    }
  }


  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userData');
    await prefs.remove('authToken');
  }

  void _navigateToProfile() {
    final normalizedRole = _userRole.toLowerCase().replaceAll(' ', '_');
    if (normalizedRole == 'wali_kelas') return;
    Navigator.pushNamed(context, '/profile');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 768;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        if (widget.pageTitle.toLowerCase() == 'dashboard') {
          SystemNavigator.pop();
        } else {
          final normalizedRole = _userRole.toLowerCase().replaceAll(' ', '_');
          String dashboardRoute;
          switch (normalizedRole) {
            case 'siswa':
              dashboardRoute = AppRoutes.siswaDashboard;
              break;
            case 'orang_tua':
            case 'orangtua':
              dashboardRoute = AppRoutes.orangtuaDashboard;
              break;
            case 'wali_kelas':
              dashboardRoute = AppRoutes.walikelasDashboard;
              break;
            case 'guru_bk':
            default:
              dashboardRoute = AppRoutes.adminDashboard;
              break;
          }
          Navigator.pushReplacementNamed(context, dashboardRoute);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFe7f3f5),
        body: Column(
          children: [
            // Navbar
            Builder(
              builder: (scaffoldContext) => Navbar(
                pageTitle: widget.pageTitle,
                userName: _userName,
                userEmail: _userEmail,
                userRole: _userRole,
                userProfile: _userProfile,
                onProfileTap: _navigateToProfile,
              ),
            ),

            // Content
            Expanded(
              child: Container(
                color: const Color(0xFFe7f3f5),
                padding: EdgeInsets.all(isSmallScreen ? 12 : 24),
                child: widget.child,
              ),
            ),

            // Bottom Navigation Bar
            Sidebar(userRole: _userRole, onLogout: _handleLogout),
          ],
        ),
      ),
    );
  }
}
