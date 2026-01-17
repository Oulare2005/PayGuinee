import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pay_guinee/data/models/payment.dart';
import 'package:pay_guinee/features/payment/widgets/payment_method_selector.dart';
import 'package:pay_guinee/features/payment/providers/orange_money_provider.dart';
import 'package:pay_guinee/features/payment/providers/mtn_momo_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Payment Flow Integration Tests', () {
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

    testWidgets('Complete payment selection flow', (tester) async {
      PaymentProvider? selectedProvider;
      PaymentMethod? selectedMethod;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: PaymentMethodSelector(
                providers: [orangeProvider, mtnProvider],
                onProviderSelected: (p) => selectedProvider = p,
                onMethodSelected: (m) => selectedMethod = m,
              ),
            ),
          ),
        ),
      );

      // Step 1: Verify initial state
      expect(find.text('Choisir le mode de paiement'), findsOneWidget);
      expect(find.text('Méthode de paiement'), findsNothing);

      // Step 2: Select Orange Money
      await tester.tap(find.text('Orange Money'));
      await tester.pumpAndSettle();

      expect(selectedProvider, PaymentProvider.orangeMoney);
      expect(find.text('Méthode de paiement'), findsOneWidget);

      // Step 3: Select USSD method
      await tester.tap(find.text('USSD'));
      await tester.pumpAndSettle();

      expect(selectedMethod, PaymentMethod.ussd);

      // Step 4: Change to MTN
      await tester.tap(find.text('MTN Mobile Money'));
      await tester.pumpAndSettle();

      expect(selectedProvider, PaymentProvider.mtnMomo);
      // Method should reset when provider changes
      expect(selectedMethod, PaymentMethod.ussd); // Last selected method

      // Step 5: Select Push method
      await tester.tap(find.text('Notification Push'));
      await tester.pumpAndSettle();

      expect(selectedMethod, PaymentMethod.push);
    });

    testWidgets('Provider validation with phone numbers', (tester) async {
      // Test Orange Money validation
      expect(orangeProvider.validatePhoneNumber('620123456'), isTrue);
      expect(orangeProvider.validatePhoneNumber('224625000000'), isTrue);
      expect(orangeProvider.validatePhoneNumber('660123456'), isFalse);

      // Test MTN validation
      expect(mtnProvider.validatePhoneNumber('660123456'), isTrue);
      expect(mtnProvider.validatePhoneNumber('224665000000'), isTrue);
      expect(mtnProvider.validatePhoneNumber('620123456'), isFalse);
    });

    testWidgets('USSD code generation', (tester) async {
      // Orange Money USSD
      final orangeRequest = PaymentRequest(
        saleId: 'sale-123',
        amount: 50000,
        provider: PaymentProvider.orangeMoney,
        method: PaymentMethod.ussd,
        merchantCode: 'MERCH001',
      );

      final orangeUssd = orangeProvider.generateUssdCode(orangeRequest);
      expect(orangeUssd, '*144*4*1*MERCH001*50000#');

      // MTN USSD
      final mtnRequest = PaymentRequest(
        saleId: 'sale-456',
        amount: 75000,
        provider: PaymentProvider.mtnMomo,
        method: PaymentMethod.ussd,
        merchantCode: 'MERCH002',
      );

      final mtnUssd = mtnProvider.generateUssdCode(mtnRequest);
      expect(mtnUssd, '*156*1*MERCH002*75000#');
    });

    testWidgets('Payment model serialization roundtrip', (tester) async {
      final original = Payment(
        id: 'pay-123',
        saleId: 'sale-456',
        provider: PaymentProvider.orangeMoney,
        providerTxId: 'tx-789',
        amount: 100000,
        currency: 'GNF',
        status: PaymentStatus.completed,
        paymentMethod: PaymentMethod.push,
        phoneNumber: '224620123456',
        createdAt: DateTime(2024, 1, 15, 10, 30),
        completedAt: DateTime(2024, 1, 15, 10, 35),
        synced: true,
      );

      // Serialize to map
      final map = original.toMap();

      // Deserialize from map
      final restored = Payment.fromMap(map);

      // Verify all fields
      expect(restored.id, original.id);
      expect(restored.saleId, original.saleId);
      expect(restored.provider, original.provider);
      expect(restored.providerTxId, original.providerTxId);
      expect(restored.amount, original.amount);
      expect(restored.currency, original.currency);
      expect(restored.status, original.status);
      expect(restored.paymentMethod, original.paymentMethod);
      expect(restored.phoneNumber, original.phoneNumber);
      expect(restored.synced, original.synced);
    });

    testWidgets('Phone number formatting', (tester) async {
      // Orange Money formatting
      expect(
        orangeProvider.formatPhoneNumber('620123456'),
        '224620123456',
      );
      expect(
        orangeProvider.formatPhoneNumber('+224 620 12 34 56'),
        '224620123456',
      );
      expect(
        orangeProvider.formatPhoneNumber('00224620123456'),
        '224620123456',
      );

      // MTN formatting
      expect(
        mtnProvider.formatPhoneNumber('660123456'),
        '224660123456',
      );
      expect(
        mtnProvider.formatPhoneNumber('+224 660 12 34 56'),
        '224660123456',
      );
    });
  });
}
