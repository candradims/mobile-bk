import '../utils/api_config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider with ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  Map<String, dynamic>? _userData;
  String? _authToken;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  Map<String, dynamic>? get userData => _userData;
  String? get authToken => _authToken;

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        _userData = result['data'];
        _authToken = result['token'];

        // Simpan ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userData', jsonEncode(_userData));
        await prefs.setString('authToken', _authToken ?? '');

        _successMessage = 'Login berhasil!';
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            result['message'] ??
            'Login gagal. Periksa kembali email dan password Anda.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (error) {
      _errorMessage =
          'Tidak dapat terhubung ke server. Pastikan server API sudah berjalan.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Step 1: Send OTP to email
  Future<Map<String, dynamic>> sendOtp({required String email}) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        _successMessage = result['message'] ?? 'Kode OTP telah dikirim!';
        _isLoading = false;
        notifyListeners();
        return {'success': true, 'message': _successMessage, 'otp_hint': result['otp_hint']};
      } else {
        _errorMessage = result['message'] ?? 'Gagal mengirim kode OTP';
        _isLoading = false;
        notifyListeners();
        return {'success': false, 'message': _errorMessage};
      }
    } catch (error) {
      _errorMessage = 'Tidak dapat terhubung ke server.';
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': _errorMessage};
    }
  }

  // Step 2: Verify OTP
  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp': otp}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        _successMessage = result['message'] ?? 'Kode OTP valid!';
        _isLoading = false;
        notifyListeners();
        return {'success': true, 'message': _successMessage};
      } else {
        _errorMessage = result['message'] ?? 'Kode OTP tidak valid';
        _isLoading = false;
        notifyListeners();
        return {'success': false, 'message': _errorMessage};
      }
    } catch (error) {
      _errorMessage = 'Tidak dapat terhubung ke server.';
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': _errorMessage};
    }
  }

  // Step 3: Reset Password
  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'new_password': newPassword}),
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        _successMessage = result['message'] ?? 'Password berhasil direset!';
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'] ?? 'Gagal reset password';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (error) {
      _errorMessage = 'Server error. Coba lagi nanti.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _userData = null;
    _authToken = null;
    notifyListeners();
  }

  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');
    final token = prefs.getString('authToken');

    if (userDataString != null && token != null) {
      _userData = jsonDecode(userDataString);
      _authToken = token;
      notifyListeners();
    }
  }
}
