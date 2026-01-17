import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay_guinee/features/payment/widgets/payment_method_selector.dart';
import 'package:pay_guinee/features/payment/providers/orange_money_provider.dart';
import 'package:pay_guinee/features/payment/providers/mtn_momo_provider.dart';
import 'package:pay_guinee/data/models/payment.dart';

void main() {
  group('PaymentProviderButtons', () {
    testWidgets('displays both provider buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              onSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Orange Money'), findsOneWidget);
      expect(find.text('MTN MoMo'), findsOneWidget);
    });

    testWidgets('calls onSelected when Orange Money is tapped', (tester) async {
      PaymentProvider? selectedProvider;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              onSelected: (provider) => selectedProvider = provider,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Orange Money'));
      await tester.pump();

      expect(selectedProvider, PaymentProvider.orangeMoney);
    });

    testWidgets('calls onSelected when MTN MoMo is tapped', (tester) async {
      PaymentProvider? selectedProvider;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              onSelected: (provider) => selectedProvider = provider,
            ),
          ),
        ),
      );

      await tester.tap(find.text('MTN MoMo'));
      await tester.pump();

      expect(selectedProvider, PaymentProvider.mtnMomo);
    });

    testWidgets('shows only Orange Money when showMtnMomo is false',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              onSelected: (_) {},
              showMtnMomo: false,
            ),
          ),
        ),
      );

      expect(find.text('Orange Money'), findsOneWidget);
      expect(find.text('MTN MoMo'), findsNothing);
    });

    testWidgets('shows only MTN MoMo when showOrangeMoney is false',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              onSelected: (_) {},
              showOrangeMoney: false,
            ),
          ),
        ),
      );

      expect(find.text('Orange Money'), findsNothing);
      expect(find.text('MTN MoMo'), findsOneWidget);
    });

    testWidgets('highlights selected provider', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentProviderButtons(
              selectedProvider: PaymentProvider.orangeMoney,
              onSelected: (_) {},
            ),
          ),
        ),
      );

      // The Orange Money button should have the orange color
      final orangeButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Orange Money'),
          matching: find.byType(ElevatedButton),
        ),
      );

      expect(
        orangeButton.style?.backgroundColor?.resolve({}),
        Colors.orange,
      );
    });
  });

  group('PaymentMethodSelector', () {
    late OrangeMoneyProvider orangeProvider;
    late MtnMomoProvider mtnProvider;

    setUp(() {
      orangeProvider = OrangeMoneyProvider();
      mtnProvider = MtnMomoProvider();
    });

    tearDown(() {
      orangeProvider.dispose();
      mtnProvider.dispose();
    });

    testWidgets('displays provider selection title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider, mtnProvider],
            ),
          ),
        ),
      );

      expect(find.text('Choisir le mode de paiement'), findsOneWidget);
    });

    testWidgets('displays all providers', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider, mtnProvider],
            ),
          ),
        ),
      );

      expect(find.text('Orange Money'), findsOneWidget);
      expect(find.text('MTN Mobile Money'), findsOneWidget);
    });

    testWidgets('shows payment methods after provider selection',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider, mtnProvider],
            ),
          ),
        ),
      );

      // Initially no payment methods
      expect(find.text('Méthode de paiement'), findsNothing);

      // Select Orange Money
      await tester.tap(find.text('Orange Money'));
      await tester.pumpAndSettle();

      // Now payment methods should be visible
      expect(find.text('Méthode de paiement'), findsOneWidget);
      expect(find.text('QR Code'), findsOneWidget);
      expect(find.text('USSD'), findsOneWidget);
      expect(find.text('Notification Push'), findsOneWidget);
    });

    testWidgets('calls onProviderSelected callback', (tester) async {
      PaymentProvider? selectedProvider;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider, mtnProvider],
              onProviderSelected: (provider) => selectedProvider = provider,
            ),
          ),
        ),
      );

      await tester.tap(find.text('MTN Mobile Money'));
      await tester.pump();

      expect(selectedProvider, PaymentProvider.mtnMomo);
    });

    testWidgets('calls onMethodSelected callback', (tester) async {
      PaymentMethod? selectedMethod;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider],
              selectedProvider: PaymentProvider.orangeMoney,
              onMethodSelected: (method) => selectedMethod = method,
            ),
          ),
        ),
      );

      await tester.tap(find.text('QR Code'));
      await tester.pump();

      expect(selectedMethod, PaymentMethod.qr);
    });

    testWidgets('respects enabled property', (tester) async {
      PaymentProvider? selectedProvider;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaymentMethodSelector(
              providers: [orangeProvider, mtnProvider],
              enabled: false,
              onProviderSelected: (provider) => selectedProvider = provider,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Orange Money'));
      await tester.pump();

      // Should not call callback when disabled
      expect(selectedProvider, isNull);
    });
  });
}
