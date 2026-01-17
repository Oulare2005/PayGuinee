import 'package:flutter_test/flutter_test.dart';
import 'package:pay_guinee/main.dart';

void main() {
  testWidgets('PayGuinée app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PayGuineeApp());

    // Verify that our app shows the title
    expect(find.text('PayGuinée'), findsOneWidget);

    // Verify that we have both mode cards
    expect(find.text('Je suis Marchand'), findsOneWidget);
    expect(find.text('Je suis Client'), findsOneWidget);
  });
}
