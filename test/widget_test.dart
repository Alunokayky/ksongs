import 'package:flutter_test/flutter_test.dart';
import 'package:ksongs/main.dart';

void main() {
  testWidgets('Ksongs app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KsongsApp());
    expect(find.text('Ksongs'), findsOneWidget);
  });
}
