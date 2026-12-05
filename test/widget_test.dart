import 'package:flutter_test/flutter_test.dart';
import 'package:omran/main.dart';

void main() {
  testWidgets('App shell smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const OmranCustomerApp());
    expect(find.text('عمران'), findsOneWidget);
  });
}
