import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:code2carbon/core/errors/app_exception.dart';
import 'package:code2carbon/features/auth/models/auth_user.dart';
import 'package:code2carbon/features/auth/screens/login_screen.dart';
import 'package:code2carbon/features/auth/screens/register_screen.dart';
import 'package:code2carbon/features/auth/services/auth_service.dart';
import 'package:code2carbon/features/auth/widgets/auth_modal_sheet.dart';
import 'package:code2carbon/features/auth/widgets/set_new_password_sheet.dart';

void main() {
  test('Phase 2 - AuthService validation checks', () {
    expect(AuthService.validateFullName(''), isNotNull);
    expect(AuthService.validateFullName('A'), isNotNull);
    expect(AuthService.validateFullName('Dr. Rajesh'), isNull);

    expect(AuthService.validateEmail(''), isNotNull);
    expect(AuthService.validateEmail('invalid-email'), isNotNull);
    expect(AuthService.validateEmail('assessor@campus.edu'), isNull);

    expect(AuthService.validatePassword(''), isNotNull);
    expect(AuthService.validatePassword('12345'), isNotNull);
    expect(AuthService.validatePassword('Secure123'), isNull);

    expect(AuthService.validateConfirmPassword('abc', 'xyz'), isNotNull);
    expect(AuthService.validateConfirmPassword('Secure123', 'Secure123'), isNull);
  });

  test('Phase 2 - AuthUser uses Supabase user ID as profile ID', () {
    final user = AuthUser.fromProfileRow(
      id: 'user-uuid-123',
      email: 'staff@campus.edu',
      profile: {
        'id': 'user-uuid-123',
        'full_name': 'Dr. Priya Nair',
        'phone': '+91 90000 00000',
        'avatar_url': null,
      },
    );

    expect(user.id, equals('user-uuid-123'));
    expect(user.email, equals('staff@campus.edu'));
    expect(user.fullName, equals('Dr. Priya Nair'));
    expect(user.name, equals('Dr. Priya Nair'));
    expect(user.isAuthenticated, isTrue);
  });

  test('Phase 2 - AuthService clears legacy simulated SharedPreferences keys',
      () async {
    SharedPreferences.setMockInitialValues({
      'auth_user_email': 'fake@demo.edu',
      'auth_user_name': 'Demo',
      'auth_user_institution': 'Fake Institute',
    });

    final service = AuthService();
    await service.clearLegacySimulatedAuthData();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_user_email'), isNull);
    expect(prefs.getString('auth_user_name'), isNull);
    expect(prefs.getString('auth_user_institution'), isNull);
  });

  test('Phase 2 - AuthService error mapping returns clear user messages', () {
    expect(
      AuthService.mapErrorMessage(
        const AuthException('Invalid login credentials'),
      ),
      contains('Invalid email or password'),
    );
    expect(
      AuthService.mapErrorMessage(const AuthException('Email not confirmed')),
      contains('confirm your email'),
    );
    expect(
      AuthService.mapErrorMessage(
        const AuthException('User already registered'),
      ),
      contains('already exists'),
    );
    expect(
      AuthService.mapErrorMessage(
        const AuthException('Email link is invalid or has expired'),
      ),
      contains('invalid or has expired'),
    );
    expect(
      AuthService.mapErrorMessage(const AppException('Custom error')),
      equals('Custom error'),
    );
  });

  testWidgets('Phase 2 - AuthModalSheet removes fake Google and Demo logins',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AuthModalSheet()),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Forgot password?'), findsOneWidget);

    // Fake auth controls must not exist
    expect(find.text('Sign in with Google'), findsNothing);
    expect(find.text('Instant Demo Assessor Login'), findsNothing);
    expect(find.text('Remember me'), findsNothing);
  });

  testWidgets('Phase 2 - LoginScreen and RegisterScreen validate empty forms',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Please enter your institutional email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.pump();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });

  testWidgets('Phase 2 - SetNewPasswordSheet validates password confirmation',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SetNewPasswordSheet()),
      ),
    );
    await tester.pump();

    expect(find.text('Set New Password'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Update Password'));
    await tester.pump();

    expect(find.text('Please enter your password'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });
}

