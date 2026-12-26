import 'package:echogrid/core/constants.dart';
import 'package:echogrid/features/auth/auth_screen.dart';
import 'package:echogrid/providers/app_state_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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
    expect(find.text('Continue Offline / SOS'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);

    await tester.tap(find.text('Sign Up'));
    await tester.pump();
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Organization'), findsNothing);

    await tester.tap(find.text('Rescue Team'));
    await tester.pump();
    expect(find.text('Organization'), findsOneWidget);
    expect(find.text('Team code (optional)'), findsOneWidget);
    expect(
      find.text('Rescue team verification is approved server-side.'),
      findsOneWidget,
    );
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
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
    await tester.ensureVisible(find.text('Continue Offline / SOS'));
    await tester.tap(find.text('Continue Offline / SOS'));
    await tester.pump();

    expect(state.offlineBypass, isTrue);
    expect(state.userRole, UserRole.citizen);
    expect(state.appMode, AppMode.disaster);
  });

  test('Manual role/mode switches set offlineBypass for DemoSwitcherPill', () {
    final AppStateProvider state = AppStateProvider();
    addTearDown(state.dispose);

    expect(state.offlineBypass, isFalse);
    state.setUserRole(UserRole.citizen);
    expect(state.offlineBypass, isTrue);
  });
}
