import 'package:flutter_test/flutter_test.dart';
import 'package:pay_guinee/data/models/payment.dart';

void main() {
  group('PaymentProvider', () {
    test('fromString returns correct provider', () {
      expect(
        PaymentProvider.fromString('orange_money'),
        PaymentProvider.orangeMoney,
      );
      expect(
        PaymentProvider.fromString('mtn_momo'),
        PaymentProvider.mtnMomo,
      );
    });

    test('fromString returns default for unknown value', () {
      expect(
        PaymentProvider.fromString('unknown'),
        PaymentProvider.orangeMoney,
      );
    });

    test('displayName returns correct value', () {
      expect(PaymentProvider.orangeMoney.displayName, 'Orange Money');
      expect(PaymentProvider.mtnMomo.displayName, 'MTN Mobile Money');
    });
  });

  group('PaymentStatus', () {
    test('fromString returns correct status', () {
      expect(PaymentStatus.fromString('pending'), PaymentStatus.pending);
      expect(PaymentStatus.fromString('processing'), PaymentStatus.processing);
      expect(PaymentStatus.fromString('completed'), PaymentStatus.completed);
      expect(PaymentStatus.fromString('failed'), PaymentStatus.failed);
      expect(PaymentStatus.fromString('cancelled'), PaymentStatus.cancelled);
    });

    test('isTerminal returns true for terminal statuses', () {
      expect(PaymentStatus.completed.isTerminal, true);
      expect(PaymentStatus.failed.isTerminal, true);
      expect(PaymentStatus.cancelled.isTerminal, true);
      expect(PaymentStatus.pending.isTerminal, false);
      expect(PaymentStatus.processing.isTerminal, false);
    });
  });

  group('PaymentMethod', () {
    test('fromString returns correct method', () {
      expect(PaymentMethod.fromString('qr'), PaymentMethod.qr);
      expect(PaymentMethod.fromString('ussd'), PaymentMethod.ussd);
      expect(PaymentMethod.fromString('push'), PaymentMethod.push);
    });
  });

  group('Payment', () {
    late Payment payment;

    setUp(() {
      payment = Payment(
        id: 'test-id',
        saleId: 'sale-id',
        provider: PaymentProvider.orangeMoney,
        amount: 10000,
        currency: 'GNF',
        paymentMethod: PaymentMethod.ussd,
        createdAt: DateTime(2024, 1, 15, 10, 30),
      );
    });

    test('toMap returns correct map', () {
      final map = payment.toMap();

      expect(map['id'], 'test-id');
      expect(map['sale_id'], 'sale-id');
      expect(map['provider'], 'orange_money');
      expect(map['amount'], 10000);
      expect(map['currency'], 'GNF');
      expect(map['status'], 'pending');
      expect(map['payment_method'], 'ussd');
      expect(map['synced'], 0);
    });

    test('fromMap creates correct payment', () {
      final map = {
        'id': 'test-id',
        'sale_id': 'sale-id',
        'provider': 'mtn_momo',
        'amount': 5000,
        'currency': 'GNF',
        'status': 'completed',
        'payment_method': 'push',
        'phone_number': '224660000000',
        'created_at': '2024-01-15T10:30:00.000',
        'completed_at': '2024-01-15T10:35:00.000',
        'synced': 1,
      };

      final result = Payment.fromMap(map);

      expect(result.id, 'test-id');
      expect(result.provider, PaymentProvider.mtnMomo);
      expect(result.amount, 5000);
      expect(result.status, PaymentStatus.completed);
      expect(result.paymentMethod, PaymentMethod.push);
      expect(result.phoneNumber, '224660000000');
      expect(result.synced, true);
    });

    test('copyWith creates new payment with updated fields', () {
      final updated = payment.copyWith(
        status: PaymentStatus.completed,
        providerTxId: 'tx-123',
      );

      expect(updated.id, payment.id);
      expect(updated.status, PaymentStatus.completed);
      expect(updated.providerTxId, 'tx-123');
      expect(updated.amount, payment.amount);
    });

    test('formattedAmount returns correct format', () {
      expect(payment.formattedAmount, '10000 GNF');
    });

    test('isSuccessful returns true only for completed', () {
      expect(payment.isSuccessful, false);
      expect(
        payment.copyWith(status: PaymentStatus.completed).isSuccessful,
        true,
      );
    });

    test('canRetry returns true for failed/cancelled', () {
      expect(payment.canRetry, false);
      expect(
        payment.copyWith(status: PaymentStatus.failed).canRetry,
        true,
      );
      expect(
        payment.copyWith(status: PaymentStatus.cancelled).canRetry,
        true,
      );
    });

    test('equality is based on id', () {
      final payment1 = Payment(
        id: 'same-id',
        saleId: 'sale-1',
        provider: PaymentProvider.orangeMoney,
        amount: 1000,
        paymentMethod: PaymentMethod.ussd,
        createdAt: DateTime.now(),
      );

      final payment2 = Payment(
        id: 'same-id',
        saleId: 'sale-2',
        provider: PaymentProvider.mtnMomo,
        amount: 2000,
        paymentMethod: PaymentMethod.push,
        createdAt: DateTime.now(),
      );

      expect(payment1, payment2);
    });
  });

  group('PaymentRequest', () {
    test('toMap returns correct map', () {
      final request = PaymentRequest(
        saleId: 'sale-123',
        amount: 50000,
        provider: PaymentProvider.orangeMoney,
        method: PaymentMethod.ussd,
        phoneNumber: '620000000',
        merchantCode: 'MERCH001',
        description: 'Test payment',
      );

      final map = request.toMap();

      expect(map['sale_id'], 'sale-123');
      expect(map['amount'], 50000);
      expect(map['provider'], 'orange_money');
      expect(map['method'], 'ussd');
      expect(map['phone_number'], '620000000');
      expect(map['merchant_code'], 'MERCH001');
      expect(map['description'], 'Test payment');
    });
  });

  group('PaymentResult', () {
    test('success factory creates successful result', () {
      final result = PaymentResult.success(
        transactionId: 'tx-123',
        providerTxId: 'prov-456',
      );

      expect(result.success, true);
      expect(result.transactionId, 'tx-123');
      expect(result.providerTxId, 'prov-456');
      expect(result.status, PaymentStatus.processing);
    });

    test('failure factory creates failed result', () {
      final result = PaymentResult.failure(
        errorCode: 'INSUFFICIENT_FUNDS',
        errorMessage: 'Solde insuffisant',
      );

      expect(result.success, false);
      expect(result.errorCode, 'INSUFFICIENT_FUNDS');
      expect(result.errorMessage, 'Solde insuffisant');
      expect(result.status, PaymentStatus.failed);
    });
  });
}
