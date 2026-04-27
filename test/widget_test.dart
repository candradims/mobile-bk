// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mobile_bk/main.dart';
import 'package:mobile_bk/providers/auth_provider.dart';
import 'package:mobile_bk/screens/login_screen.dart';

void main() {
  testWidgets('App should start with login screen', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that login screen is shown
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Selamat Datang'), findsOneWidget);
  });

  testWidgets('Login screen should have all required fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => AuthProvider(),
          child: const LoginScreen(),
        ),
      ),
    );

    // Verify email field exists
    expect(find.text('Email'), findsOneWidget);

    // Verify password field exists
    expect(find.text('Password'), findsOneWidget);

    // Verify role dropdown exists
    expect(find.text('Pilih Role'), findsOneWidget);

    // Verify login button exists
    expect(find.text('MASUK'), findsOneWidget);

    // Verify forgot password link exists
    expect(find.text('Lupa Password?'), findsOneWidget);
  });

  test('AuthProvider should initialize with correct default values', () {
    final authProvider = AuthProvider();

    expect(authProvider.isLoading, false);
    expect(authProvider.errorMessage, null);
    expect(authProvider.successMessage, null);
    expect(authProvider.userData, null);
    expect(authProvider.authToken, null);
  });
}
