import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('Sweet Shop app loads correctly', (WidgetTester tester) async {
    // Build the SweetShop app
    await tester.pumpWidget(const SweetShopApp());

    // Check if the app title appears
    expect(find.text('Sweet Shop'), findsOneWidget);
  });
}
