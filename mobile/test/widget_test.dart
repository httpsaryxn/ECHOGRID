import 'package:echogrid/features/auth/auth_screen.dart';
import 'package:echogrid/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EchoGrid boots to AuthScreen and reaches Home after bypass',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EchoGridApp());
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('EchoGrid'), findsOneWidget);

    // Dismiss auth gate via DemoSwitcherPill -> Calm to verify editorial Home
    await tester.tap(find.text('Sunny'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AuthScreen), findsNothing);
    expect(find.text('KHARGHAR'), findsOneWidget);
    expect(find.text('Humidity'), findsOneWidget);
    expect(find.text('Rainfall / hr'), findsOneWidget);
  });
}
