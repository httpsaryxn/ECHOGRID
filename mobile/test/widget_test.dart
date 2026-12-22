import 'package:echogrid/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EchoGrid renders seamless editorial weather Home screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EchoGridApp());
    expect(find.text('EchoGrid'), findsOneWidget);
    expect(find.text('KHARGHAR'), findsOneWidget);
    expect(find.text('Humidity'), findsOneWidget);
    expect(find.text('Rainfall / hr'), findsOneWidget);
  });
}
