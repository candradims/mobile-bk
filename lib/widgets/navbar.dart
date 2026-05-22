import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../services/notifikasi_navbar.dart';

class Navbar extends StatefulWidget {
  final String pageTitle;
  final String userName;
  final String userEmail;
  final String userRole;
  final String? userProfile;
  final VoidCallback? onProfileTap;

  const Navbar({
    super.key,
    this.pageTitle = 'Dashboard',
    this.userName = 'User',
    this.userEmail = '',
    this.userRole = 'admin',
    this.userProfile,
    this.onProfileTap,
  });

  @override
  State<Navbar> createState() => _NavbarState();
}

class _NavbarState extends State<Navbar> {
  late Timer _timer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _currentTime = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  String _formatDate(DateTime date) {
    final days = [
      'Minggu',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
    ];
    final months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final dayName = days[date.weekday % 7];
    final day = date.day;
    final month = months[date.month - 1];
    final year = date.year;

    return '$dayName, $day $month $year';
  }

  String _getRoleDisplayName(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Admin';
      case 'siswa':
        return 'Siswa';
      case 'orangtua':
      case 'orang_tua':
        return 'Orang Tua';
      case 'guru_bk':
        return 'Guru BK';
      default:
        return 'User';
    }
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return 'U';

    final names = name.trim().split(RegExp(r'\s+'));
    if (names.length == 1) return names[0][0].toUpperCase();

    return '${names.first[0]}${names.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;
    final isMediumScreen = screenWidth >= 600 && screenWidth < 900;
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return Container(
      // Taller navbar on mobile to fit more info + status bar
      height: (isSmallScreen ? 110 : 85) + statusBarHeight,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.accent2],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background Pattern
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _BackgroundPatternPainter()),
            ),
          ),

          // Content
          Padding(
            padding: EdgeInsets.only(
              top: statusBarHeight + (isSmallScreen ? 8 : 0),
              bottom: isSmallScreen ? 8 : 0,
              left: isSmallScreen ? 12 : 16,
              right: isSmallScreen ? 12 : 16,
            ),
            child:
                isSmallScreen
                    ? _buildMobileLayout()
                    : Row(
                      children: [
                        // Left side - Menu toggle and Page title
                        Expanded(
                          flex: isMediumScreen ? 2 : 3,
                          child: _buildLeftSection(false),
                        ),

                        // Center - Time and Date
                        Expanded(flex: 2, child: _buildCenterSection()),

                        // Right side - User Profile
                        Expanded(
                          flex: isMediumScreen ? 2 : 3,
                          child: _buildRightSection(false),
                        ),
                      ],
                    ),
          ),
        ],
      ),
    );
  }

  // New mobile-optimized layout
  Widget _buildMobileLayout() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Top row: Menu + Title + Profile
        Row(
          children: [
            // Page title
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.secondary, AppColors.success],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.pageTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Notifikasi (Siswa & Orang Tua only)
            if (['siswa', 'orangtua', 'orang_tua', 'orang tua'].contains(widget.userRole.toLowerCase())) ...[
              NotifikasiNavbar(userRole: widget.userRole),
              const SizedBox(width: 8),
            ],
            // Profile avatar
            _buildMobileAvatar(),
          ],
        ),
        const SizedBox(height: 8),
        // Bottom row: Time + User name
        Row(
          children: [
            // Time and date compact
            _buildMobileTimeSection(),
            const SizedBox(width: 6),
            // User name
            _buildMobileUserName(),
          ],
        ),
      ],
    );
  }

  Widget _buildMobileTimeSection() {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.access_time_rounded,
              color: Colors.white.withValues(alpha: 0.9),
              size: 14,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                _formatTime(_currentTime),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileUserName() {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_rounded, color: AppColors.secondary, size: 14),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                widget.userName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileAvatar() {
    return GestureDetector(
      onTap: widget.onProfileTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(
            colors: [
              AppColors.secondary,
              AppColors.success,
              AppColors.accent2,
              AppColors.secondary,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
        padding: const EdgeInsets.all(2),
        child: ClipOval(
          child:
              widget.userProfile != null
                  ? Image.network(
                    widget.userProfile!,
                    fit: BoxFit.cover,
                    width: 36,
                    height: 36,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildMobileInitialsAvatar();
                    },
                  )
                  : _buildMobileInitialsAvatar(),
        ),
      ),
    );
  }

  Widget _buildMobileInitialsAvatar() {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1e293b), Color(0xFF334155)],
        ),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          _getInitials(widget.userName),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildLeftSection(bool isSmallScreen) {
    return Row(
      children: [

        // Page Title with Icon
        Expanded(
          child: Row(
            children: [
              Container(
                width: 6,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.secondary, AppColors.success],
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: ShaderMask(
                  shaderCallback:
                      (bounds) => const LinearGradient(
                        colors: [Colors.white, Color(0xCCFFFFFF)],
                      ).createShader(bounds),
                  child: Text(
                    widget.pageTitle,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 18 : 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }



  Widget _buildCenterSection() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _formatTime(_currentTime),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1,
            shadows: [
              Shadow(
                color: Color(0x4D000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _formatDate(_currentTime),
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.8),
            letterSpacing: 0.3,
            shadows: const [
              Shadow(
                color: Color(0x33000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRightSection(bool isSmallScreen) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (['siswa', 'orangtua', 'orang_tua', 'orang tua'].contains(widget.userRole.toLowerCase())) ...[
          NotifikasiNavbar(userRole: widget.userRole),
          const SizedBox(width: 12),
        ],
        Flexible(child: _buildUserProfile(isSmallScreen))
      ],
    );
  }

  Widget _buildUserProfile(bool isSmallScreen) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onProfileTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar with Gradient Border + Status
              _buildAvatar(),
              if (!isSmallScreen) ...[
                const SizedBox(width: 10),
                Flexible(child: _buildUserInfo()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 50,
      height: 45,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            AppColors.secondary,
            AppColors.success,
            AppColors.accent2,
            AppColors.secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.5),
            blurRadius: 12,
          ),
        ],
      ),
      padding: const EdgeInsets.all(3),
      child: Stack(
        children: [
          // Avatar Image or Initials
          Container(
            decoration: const BoxDecoration(shape: BoxShape.circle),
            child: ClipOval(
              child:
                  widget.userProfile != null
                      ? Image.network(
                        widget.userProfile!,
                        fit: BoxFit.cover,
                        width: 44,
                        height: 39,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildInitialsAvatar();
                        },
                      )
                      : _buildInitialsAvatar(),
            ),
          ),

          // Online Status Dot
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF1e293b), width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsAvatar() {
    return Container(
      width: 44,
      height: 39,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1e293b), Color(0xFF334155)],
        ),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          _getInitials(widget.userName),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildUserInfo() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 140),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.userName,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: Color(0x66000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            widget.userEmail.isNotEmpty
                ? widget.userEmail
                : _getRoleDisplayName(widget.userRole),
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.85),
              fontStyle: FontStyle.italic,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BackgroundPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 =
        Paint()
          ..color = Colors.white.withValues(alpha: 0.05)
          ..style = PaintingStyle.fill;

    final paint2 =
        Paint()
          ..color = AppColors.secondary.withValues(alpha: 0.1)
          ..style = PaintingStyle.fill;

    final paint3 =
        Paint()
          ..color = AppColors.success.withValues(alpha: 0.05)
          ..style = PaintingStyle.fill;

    // Draw circles
    canvas.drawCircle(
      Offset(size.width * 0.2, size.height * 0.2),
      size.width * 0.15,
      paint1,
    );

    canvas.drawCircle(
      Offset(size.width * 0.8, size.height * 0.8),
      size.width * 0.12,
      paint2,
    );

    canvas.drawCircle(
      Offset(size.width * 0.4, size.height * 0.6),
      size.width * 0.08,
      paint3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
