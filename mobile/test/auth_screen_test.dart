import 'dart:async';
import 'dart:io';

import 'package:echogrid/core/constants.dart';
import 'package:echogrid/features/auth/auth_screen.dart';
import 'package:echogrid/features/auth/auth_widgets.dart';
import 'package:echogrid/features/auth/border_glow.dart';
import 'package:echogrid/providers/app_state_provider.dart';
import 'package:echogrid/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Widget _wrapAuth(AppStateProvider state) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: state,
    child: const MaterialApp(home: AuthScreen()),
  );
}

void main() {
  testWidgets(
      'AuthScreen shows Sign In fields, Rescue Team signup fields, and no client is_verified toggle',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(_wrapAuth(state));

    expect(find.text('Sign in to EchoGrid'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(
      find.text('Emergency SOS always works offline without an account.'),
      findsNothing,
    );
    expect(find.byType(BackdropFilter), findsWidgets);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Organization'), findsNothing);
    expect(find.text('Team code'), findsNothing);

    await tester.tap(find.text('Rescue Team'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsNothing);
    expect(find.text('Rescue Unit'), findsNothing);
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Create Account'), findsOneWidget);
    expect(
      find.text('Rescue team verification is approved server-side.'),
      findsOneWidget,
    );
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(Checkbox), findsNothing);

    // Verify exact vertical field order:
    // 1. Full name, 2. Organization, 3. Team code, 4. Email, 5. Password
    final double yFullName = tester
        .getTopLeft(find.widgetWithText(TextFormField, 'Full name'))
        .dy;
    final double yOrg = tester
        .getTopLeft(find.widgetWithText(TextFormField, 'Organization'))
        .dy;
    final double yTeamCode = tester
        .getTopLeft(find.widgetWithText(TextFormField, 'Team code'))
        .dy;
    final double yEmail =
        tester.getTopLeft(find.widgetWithText(TextFormField, 'Email')).dy;
    final double yPassword =
        tester.getTopLeft(find.widgetWithText(TextFormField, 'Password')).dy;
    expect(yFullName < yOrg, isTrue);
    expect(yOrg < yTeamCode, isTrue);
    expect(yTeamCode < yEmail, isTrue);
    expect(yEmail < yPassword, isTrue);

    // Validate all visible Rescue Team fields on Create Account tap
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Enter your organization'), findsOneWidget);
    expect(find.text('Enter your team code'), findsOneWidget);
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets(
      'AuthScreen disables BackdropFilter when low power or Disaster Mode is active',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(_wrapAuth(state));
    expect(find.byType(BackdropFilter), findsWidgets);

    state.setSimulatedBattery(12);
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);

    state.setSimulatedBattery(80);
    state.setAppMode(AppMode.disaster);
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('Offline SOS bypass enters Disaster Mode as Citizen',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(_wrapAuth(state));
    await tester.ensureVisible(find.text('SOS'));
    await tester.tap(find.text('SOS'));
    await tester.pump();

    expect(state.offlineBypass, isTrue);
    expect(state.userRole, UserRole.citizen);
    expect(state.appMode, AppMode.disaster);
  });

  test('Manual role/mode switches set offlineBypass for DemoSwitcherPill', () {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    expect(state.showAuthGate, isTrue);
    expect(state.offlineBypass, isFalse);
    state.setUserRole(UserRole.citizen);
    expect(state.offlineBypass, isTrue);
    expect(state.showAuthGate, isFalse);
  });

  testWidgets(
      'Sign In offers Forgot password, Google placeholder, 6-digit code sheet, and Sign up link',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(_wrapAuth(state));

    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(GoogleLogo), findsOneWidget);
    expect(find.text('Email 6-digit code'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('SOS'),
        matching: find.byType(BorderGlow),
      ),
      findsOneWidget,
    );
    expect(find.text('New to EchoGrid? Sign up', findRichText: true), findsOneWidget);

    // Forgot password sheet
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset password'), findsOneWidget);
    expect(find.text('Send Reset Link'), findsOneWidget);
    Navigator.of(tester.element(find.text('Reset password'))).pop();
    await tester.pumpAndSettle();

    // Email 6-digit code sheet validation, error clearing, and button icon sizing
    expect(find.byIcon(Icons.mark_email_unread_outlined), findsOneWidget);
    final Size emailIconSize =
        tester.getSize(find.byIcon(Icons.mark_email_unread_outlined));
    final Size googleLogoSize = tester.getSize(find.byType(GoogleLogo));
    expect(emailIconSize, googleLogoSize);

    await tester.ensureVisible(find.text('Email 6-digit code'));
    await tester.tap(find.text('Email 6-digit code'));
    await tester.pumpAndSettle();
    expect(find.text('Send Code'), findsOneWidget);

    await tester.tap(find.text('Send Code'));
    await tester.pump();
    expect(find.text('Enter your email address'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Email').last,
      'bad-email',
    );
    await tester.pump();
    expect(find.text('Enter your email address'), findsNothing);

    await tester.tap(find.text('Send Code'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Email').last,
      'citizen@echogrid.org',
    );
    await tester.tap(find.text('Send Code'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Auth is not configured for this build'),
      findsOneWidget,
    );

    Navigator.of(tester.element(find.text('Send Code'))).pop();
    await tester.pumpAndSettle();

    // Google Sign-In shows clear non-blocking error when auth is unconfigured
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Auth is not configured for this build'),
      findsOneWidget,
    );

    // Switch to Sign Up via bottom link
    await tester.ensureVisible(
      find.text('New to EchoGrid? Sign up', findRichText: true),
    );
    await tester.tap(find.text('New to EchoGrid? Sign up', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('Create your EchoGrid profile'), findsOneWidget);
  });

  testWidgets('OS reduced-motion disables BackdropFilter and layered shadows',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppStateProvider>.value(
        value: state,
        child: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: AuthScreen()),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    final Iterable<DecoratedBox> boxes =
        tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
    final bool hasBoxShadow = boxes.any((DecoratedBox box) {
      final Decoration dec = box.decoration;
      return dec is BoxDecoration && (dec.boxShadow?.isNotEmpty ?? false);
    });
    expect(hasBoxShadow, isFalse);
  });

  testWidgets(
      'Sign In inline validation keeps Sign In and SOS button positions fixed',
      (WidgetTester tester) async {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    await tester.pumpWidget(_wrapAuth(state));

    final double initialSignInY =
        tester.getTopLeft(find.widgetWithText(FilledButton, 'Sign In')).dy;
    final double initialSosY = tester.getTopLeft(find.text('SOS')).dy;

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(
      tester.getTopLeft(find.widgetWithText(FilledButton, 'Sign In')).dy,
      initialSignInY,
    );
    expect(tester.getTopLeft(find.text('SOS')).dy, initialSosY);
  });

  test('SupabaseService.friendlyError maps auth, OTP, rate-limit, offline, and OAuth errors',
      () {
    expect(
      SupabaseService.friendlyError(
        const AuthException('Invalid login credentials'),
      ),
      contains('Incorrect email or password'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('Email not confirmed'),
      ),
      contains('Confirm your email'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('For security purposes, rate limit exceeded'),
      ),
      contains('Too many attempts'),
    );
    expect(
      SupabaseService.friendlyError(TimeoutException('timed out')),
      contains('No internet connection or request timed out'),
    );
    expect(
      SupabaseService.friendlyError(const SocketException('offline')),
      contains('No internet connection or request timed out'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('Token has expired or is invalid'),
        isOtpVerify: true,
      ),
      contains('Code is invalid or expired'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('Unsupported provider: provider is not enabled'),
        isGoogle: true,
      ),
      contains('not enabled on the server yet'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('access_denied'),
        isGoogle: true,
      ),
      contains('cancelled'),
    );
    expect(
      SupabaseService.friendlyError(
        const SocketException('offline'),
        isGoogle: true,
      ),
      contains('Google sign-in could not connect'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('User already registered'),
      ),
      contains('already exists'),
    );
    expect(
      SupabaseService.friendlyError(
        const AuthException('Password should be at least 6 characters'),
      ),
      contains('Password is too weak'),
    );
    expect(
      SupabaseService.friendlyError(
        const PostgrestException(message: 'permission denied', code: '42501'),
      ),
      contains('profile setup was blocked'),
    );
  });
}
