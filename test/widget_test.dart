import 'package:flutter_test/flutter_test.dart';
import 'package:sales_field_test/main.dart';

void main() {
  testWidgets('Splash tampil', (tester) async {
    await tester.pumpWidget(const SalesFieldApp());
    expect(find.text('SALES FIELD'), findsOneWidget);
  });
}
