import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import '../routes/app_routes.dart';

class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({super.key});

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // OTP
  final List<TextEditingController> _otpControllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  int _currentStep = 1; // 1=Email, 2=OTP, 3=Reset
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;
  String _focusedField = '';
  String _email = '';

  // Countdown
  int _countdown = 0;
  Timer? _countdownTimer;

  // Message
  String _messageType = '';
  String _messageText = '';

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    for (var c in _otpControllers) {
      c.dispose();
    }
    for (var f in _otpFocusNodes) {
      f.dispose();
    }
    _countdownTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _countdown = 300); // 5 minutes
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown <= 0) {
        timer.cancel();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  String _formatCountdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _setMessage(String type, String text) {
    setState(() {
      _messageType = type;
      _messageText = text;
    });
  }

  void _clearMessage() {
    setState(() {
      _messageType = '';
      _messageText = '';
    });
  }

  // === Step 1: Send OTP ===
  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    _clearMessage();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final result = await authProvider.sendOtp(
      email: _emailController.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        _email = _emailController.text.trim();
        _setMessage('success', result['message'] ?? 'Kode OTP telah dikirim!');
        _startCountdown();

        // Auto-fill OTP hint if provided (dev mode)
        if (result['otp_hint'] != null) {
          final digits = result['otp_hint'].toString().split('');
          for (int i = 0; i < digits.length && i < 4; i++) {
            _otpControllers[i].text = digits[i];
          }
        }

        setState(() => _currentStep = 2);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _otpFocusNodes[0].requestFocus();
        });
      } else {
        _setMessage('error', result['message'] ?? 'Gagal mengirim kode OTP');
      }
    }
  }

  // === Step 2: Verify OTP ===
  Future<void> _handleVerifyOtp() async {
    final otpCode = _otpControllers.map((c) => c.text).join();
    if (otpCode.length != 4) {
      _setMessage('error', 'Masukkan 4 digit kode OTP!');
      return;
    }

    setState(() => _isLoading = true);
    _clearMessage();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final result = await authProvider.verifyOtp(
      email: _email,
      otp: otpCode,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        _setMessage('success', 'Kode OTP valid!');
        _countdownTimer?.cancel();
        setState(() => _currentStep = 3);
      } else {
        _setMessage(
            'error', result['message'] ?? 'Kode OTP tidak valid');
      }
    }
  }

  // === Step 3: Reset Password ===
  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      _showPasswordMismatchDialog();
      return;
    }

    setState(() => _isLoading = true);
    _clearMessage();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.resetPassword(
      email: _email,
      newPassword: _passwordController.text,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (success) {
        _showSuccessDialog();
      } else {
        _setMessage(
          'error',
          authProvider.errorMessage ?? 'Gagal reset password',
        );
      }
    }
  }

  // === Resend OTP ===
  Future<void> _handleResendOtp() async {
    if (_countdown > 0) return;

    setState(() => _isLoading = true);
    _clearMessage();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final result = await authProvider.sendOtp(email: _email);

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        _setMessage('success', 'Kode OTP baru telah dikirim!');
        _startCountdown();
        for (var c in _otpControllers) {
          c.clear();
        }
        _otpFocusNodes[0].requestFocus();
      } else {
        _setMessage('error', result['message'] ?? 'Gagal mengirim ulang OTP');
      }
    }
  }

  void _handleBackStep() {
    _clearMessage();
    if (_currentStep == 2) {
      setState(() {
        _currentStep = 1;
        for (var c in _otpControllers) {
          c.clear();
        }
      });
      _countdownTimer?.cancel();
    } else if (_currentStep == 3) {
      setState(() {
        _currentStep = 2;
        for (var c in _otpControllers) {
          c.clear();
        }
      });
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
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
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'BERHASIL!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Password Anda berhasil diperbarui.\nSilakan login dengan password baru Anda.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pop();
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      }
    });
  }

  void _showPasswordMismatchDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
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
                  color: AppColors.error.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.error.withValues(alpha: 0.3),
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
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withValues(alpha: 0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.error_outline,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Password Tidak Cocok!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Password baru dan konfirmasi password harus sama. Silakan periksa kembali.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 4,
                        shadowColor: AppColors.error.withValues(alpha: 0.5),
                      ),
                      child: const Text(
                        'MENGERTI',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 1:
        return 'Masukkan Email';
      case 2:
        return 'Verifikasi OTP';
      case 3:
        return 'Reset Password';
      default:
        return '';
    }
  }

  String _getStepDesc() {
    switch (_currentStep) {
      case 1:
        return 'Masukkan email yang terdaftar untuk menerima kode OTP';
      case 2:
        return 'Masukkan 4 digit kode OTP yang dikirim ke $_email';
      case 3:
        return 'Buat password baru untuk akun Anda';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.darker, AppColors.dark, AppColors.primary],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 500,
                    minHeight: screenHeight * 0.6,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.darkBg.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.secondary.withValues(alpha: 0.2),
                          blurRadius: 40,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(36),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Back button
                            _buildBackButton(),
                            const SizedBox(height: 12),

                            // Step Indicator
                            _buildStepIndicator(),
                            const SizedBox(height: 20),

                            // Logo
                            _buildIcon(),
                            const SizedBox(height: 24),

                            // Title & Description
                            _buildTitle(),
                            const SizedBox(height: 8),
                            _buildSubtitle(),
                            const SizedBox(height: 28),

                            // Message Box
                            if (_messageText.isNotEmpty) ...[
                              _buildMessageBox(),
                              const SizedBox(height: 20),
                            ],

                            // Step Content
                            if (_currentStep == 1) _buildStep1Email(),
                            if (_currentStep == 2) _buildStep2Otp(),
                            if (_currentStep == 3) _buildStep3Reset(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () {
          if (_currentStep == 1) {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          } else {
            _handleBackStep();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [1, 2, 3].map((s) {
        final isActive = s <= _currentStep;
        final isCurrent = s == _currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isCurrent ? 32 : 10,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: isActive
                ? const LinearGradient(
                    colors: [AppColors.secondary, AppColors.success],
                  )
                : null,
            color: isActive ? null : Colors.white.withValues(alpha: 0.15),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildIcon() {
    return Center(
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(alpha: 0.4),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        padding: const EdgeInsets.all(3),
        child: ClipOval(
          child: Image.asset(
            'assets/images/logo_bk.jpeg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: AppColors.primary,
                child:
                    const Icon(Icons.school, size: 40, color: Colors.white),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      _getStepTitle(),
      style: const TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: AppColors.secondary,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildSubtitle() {
    return Text(
      _getStepDesc(),
      style: TextStyle(
        fontSize: 14,
        color: Colors.white.withValues(alpha: 0.6),
        height: 1.5,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildMessageBox() {
    final isError = _messageType == 'error';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isError
            ? const Color(0xFFef4444).withValues(alpha: 0.1)
            : const Color(0xFF22c55e).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError
              ? const Color(0xFFef4444).withValues(alpha: 0.3)
              : const Color(0xFF22c55e).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Text(
            isError ? '⚠️' : '✅',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _messageText,
              style: TextStyle(
                color: isError
                    ? const Color(0xFFf87171)
                    : const Color(0xFF4ade80),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============== STEP 1: EMAIL ==============
  Widget _buildStep1Email() {
    return Column(
      children: [
        _buildEmailField(),
        const SizedBox(height: 24),
        _buildActionButton(
          label: 'KIRIM KODE OTP',
          onPressed: _isLoading ? null : _handleSendOtp,
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Focus(
      onFocusChange: (hasFocus) {
        setState(() => _focusedField = hasFocus ? 'email' : '');
      },
      child: TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(color: Colors.white),
        decoration: _inputDecoration(
          label: 'Email',
          icon: Icons.email_outlined,
          field: 'email',
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Email tidak boleh kosong';
          }
          if (!value.contains('@')) {
            return 'Email tidak valid';
          }
          return null;
        },
      ),
    );
  }

  // ============== STEP 2: OTP ==============
  Widget _buildStep2Otp() {
    return Column(
      children: [
        // OTP Input Boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (index) {
            return Container(
              width: 65,
              height: 70,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: TextFormField(
                controller: _otpControllers[index],
                focusNode: _otpFocusNodes[index],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: _otpControllers[index].text.isNotEmpty
                      ? AppColors.secondary.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.03),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: _otpControllers[index].text.isNotEmpty
                          ? AppColors.secondary.withValues(alpha: 0.3)
                          : AppColors.secondary.withValues(alpha: 0.15),
                      width: 2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.secondary.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (value) {
                  if (value.isNotEmpty && index < 3) {
                    _otpFocusNodes[index + 1].requestFocus();
                  }
                  setState(() {}); // rebuild for fill color
                },
                onTap: () {
                  // Select all text on tap
                  _otpControllers[index].selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: _otpControllers[index].text.length,
                  );
                },
              ),
            );
          }),
        ),
        const SizedBox(height: 20),

        // Countdown / Resend
        if (_countdown > 0)
          RichText(
            text: TextSpan(
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 13,
              ),
              children: [
                const TextSpan(text: 'Kode berlaku: '),
                TextSpan(
                  text: _formatCountdown(_countdown),
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Belum menerima kode? ',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 13,
                ),
              ),
              GestureDetector(
                onTap: _isLoading ? null : _handleResendOtp,
                child: const Text(
                  'Kirim Ulang',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 24),

        _buildActionButton(
          label: 'VERIFIKASI OTP',
          onPressed: (_isLoading ||
                  _otpControllers.map((c) => c.text).join().length != 4)
              ? null
              : _handleVerifyOtp,
        ),
      ],
    );
  }

  Widget _buildRequirementRow(String text, bool isMet) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: isMet ? AppColors.success : Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: isMet ? Colors.white : Colors.white.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ============== STEP 3: RESET PASSWORD ==============
  Widget _buildStep3Reset() {
    return Column(
      children: [
        // Informasi Syarat Password
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.secondary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Syarat Password Baru:',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildRequirementRow('Minimal 8 karakter', _passwordController.text.length >= 8),
              _buildRequirementRow('Mengandung huruf', _passwordController.text.contains(RegExp(r'[a-zA-Z]'))),
              _buildRequirementRow('Mengandung angka', _passwordController.text.contains(RegExp(r'[0-9]'))),
            ],
          ),
        ),
        const SizedBox(height: 24),

        _buildPasswordField(),
        const SizedBox(height: 20),
        _buildConfirmPasswordField(),
        const SizedBox(height: 8),

        // Password match indicator
        if (_confirmPasswordController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Row(
              children: [
                Icon(
                  _passwordController.text ==
                          _confirmPasswordController.text
                      ? Icons.check_circle
                      : Icons.warning_amber_rounded,
                  size: 16,
                  color: _passwordController.text ==
                          _confirmPasswordController.text
                      ? const Color(0xFF4ade80)
                      : const Color(0xFFf87171),
                ),
                const SizedBox(width: 8),
                Text(
                  _passwordController.text ==
                          _confirmPasswordController.text
                      ? 'Password cocok'
                      : 'Password tidak cocok',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _passwordController.text ==
                            _confirmPasswordController.text
                        ? const Color(0xFF4ade80)
                        : const Color(0xFFf87171),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),
        _buildActionButton(
          label: 'RESET PASSWORD',
          onPressed: _isLoading ? null : _handleResetPassword,
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Focus(
      onFocusChange: (hasFocus) {
        setState(() => _focusedField = hasFocus ? 'password' : '');
      },
      child: TextFormField(
        controller: _passwordController,
        obscureText: !_showPassword,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: const TextStyle(color: Colors.white),
        onChanged: (_) => setState(() {}),
        decoration: _inputDecoration(
          label: 'Password Baru',
          icon: Icons.lock_outline,
          field: 'password',
          suffixIcon: IconButton(
            icon: Icon(
              _showPassword ? Icons.visibility : Icons.visibility_off,
              color: AppColors.textGray,
            ),
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Password tidak boleh kosong';
          }
          if (value.length < 8) {
            return 'Password minimal 8 karakter';
          }
          if (!value.contains(RegExp(r'[a-zA-Z]'))) {
            return 'Password harus mengandung huruf';
          }
          if (!value.contains(RegExp(r'[0-9]'))) {
            return 'Password harus mengandung angka';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return Focus(
      onFocusChange: (hasFocus) {
        setState(() => _focusedField = hasFocus ? 'confirmPassword' : '');
      },
      child: TextFormField(
        controller: _confirmPasswordController,
        obscureText: !_showConfirmPassword,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: const TextStyle(color: Colors.white),
        onChanged: (_) => setState(() {}),
        decoration: _inputDecoration(
          label: 'Konfirmasi Password',
          icon: Icons.lock_outline,
          field: 'confirmPassword',
          suffixIcon: IconButton(
            icon: Icon(
              _showConfirmPassword
                  ? Icons.visibility
                  : Icons.visibility_off,
              color: AppColors.textGray,
            ),
            onPressed: () =>
                setState(() => _showConfirmPassword = !_showConfirmPassword),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Konfirmasi password tidak boleh kosong';
          }
          if (value != _passwordController.text) {
            return 'Password tidak cocok';
          }
          return null;
        },
      ),
    );
  }

  // ============== SHARED WIDGETS ==============
  Widget _buildActionButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary,
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: AppColors.secondary.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.1),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    required String field,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: _focusedField == field
            ? AppColors.secondary
            : AppColors.textGray,
      ),
      prefixIcon: Icon(
        icon,
        color: _focusedField == field
            ? AppColors.secondary
            : AppColors.textGray,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
            const BorderSide(color: AppColors.secondary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
    );
  }
}
