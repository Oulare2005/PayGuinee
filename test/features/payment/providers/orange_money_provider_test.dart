import 'package:flutter_test/flutter_test.dart';
import 'package:pay_guinee/features/payment/providers/orange_money_provider.dart';
import 'package:pay_guinee/features/payment/config/orange_money_config.dart';
import 'package:pay_guinee/data/models/payment.dart';

void main() {
  late OrangeMoneyProvider provider;

  setUp(() {
    provider = OrangeMoneyProvider();
  });

  tearDown(() {
    provider.dispose();
  });

  group('OrangeMoneyProvider', () {
    test('providerType returns orangeMoney', () {
      expect(provider.providerType, PaymentProvider.orangeMoney);
    });

    test('displayName returns correct value', () {
      expect(provider.displayName, 'Orange Money');
    });

    test('minAmount returns correct value', () {
      expect(provider.minAmount, OrangeMoneyConfig.minTransactionAmount);
    });

    test('maxAmount returns correct value', () {
      expect(provider.maxAmount, OrangeMoneyConfig.maxTransactionAmount);
    });
  });

  group('validatePhoneNumber', () {
    test('validates correct Orange Guinea numbers', () {
      // Valid prefixes: 620-629
      expect(provider.validatePhoneNumber('620000000'), true);
      expect(provider.validatePhoneNumber('621123456'), true);
      expect(provider.validatePhoneNumber('625999999'), true);
      expect(provider.validatePhoneNumber('629111111'), true);
    });

    test('validates with country code', () {
      expect(provider.validatePhoneNumber('224620000000'), true);
      expect(provider.validatePhoneNumber('224625123456'), true);
    });

    test('validates with 00 prefix', () {
      expect(provider.validatePhoneNumber('00224620000000'), true);
    });

    test('rejects invalid prefixes', () {
      // MTN prefixes (660-669)
      expect(provider.validatePhoneNumber('660000000'), false);
      expect(provider.validatePhoneNumber('665123456'), false);

      // Other invalid prefixes
      expect(provider.validatePhoneNumber('630000000'), false);
      expect(provider.validatePhoneNumber('610000000'), false);
    });

    test('rejects invalid length', () {
      expect(provider.validatePhoneNumber('62000000'), false); // Too short
      expect(provider.validatePhoneNumber('6200000000'), false); // Too long
    });
  });

  group('formatPhoneNumber', () {
    test('formats local number to international', () {
      expect(provider.formatPhoneNumber('620000000'), '224620000000');
    });

    test('keeps already international number', () {
      expect(provider.formatPhoneNumber('224620000000'), '224620000000');
    });

    test('handles 00 prefix', () {
      expect(provider.formatPhoneNumber('00224620000000'), '224620000000');
    });

    test('removes non-digit characters', () {
      expect(provider.formatPhoneNumber('+224 620 00 00 00'), '224620000000');
      expect(provider.formatPhoneNumber('620-000-000'), '224620000000');
    });
  });

  group('generateUssdCode', () {
    test('generates correct USSD code', () {
      final request = PaymentRequest(
        saleId: 'sale-123',
        amount: 10000,
        provider: PaymentProvider.orangeMoney,
        method: PaymentMethod.ussd,
        merchantCode: 'MERCH001',
      );

      final ussdCode = provider.generateUssdCode(request);

      expect(ussdCode, '*144*4*1*MERCH001*10000#');
    });

    test('generates USSD code without merchant code', () {
      final request = PaymentRequest(
        saleId: 'sale-123',
        amount: 5000,
        provider: PaymentProvider.orangeMoney,
        method: PaymentMethod.ussd,
      );

      final ussdCode = provider.generateUssdCode(request);

      expect(ussdCode, '*144*4*1**5000#');
    });
  });

  group('getErrorMessage', () {
    test('returns correct French error messages', () {
      expect(
        provider.getErrorMessage('INSUFFICIENT_FUNDS'),
        contains('Solde insuffisant'),
      );
      expect(
        provider.getErrorMessage('INVALID_PIN'),
        contains('Code PIN incorrect'),
      );
      expect(
        provider.getErrorMessage('ACCOUNT_LOCKED'),
        contains('bloqué'),
      );
    });

    test('returns default message for unknown code', () {
      expect(
        provider.getErrorMessage('UNKNOWN_CODE'),
        contains('erreur'),
      );
    });
  });
}

// Tests for OrangeMoneyConfig
void configTests() {
  group('OrangeMoneyConfig', () {
    test('validPrefixes contains all Orange Guinea prefixes', () {
      expect(OrangeMoneyConfig.validPrefixes, contains('620'));
      expect(OrangeMoneyConfig.validPrefixes, contains('629'));
      expect(OrangeMoneyConfig.validPrefixes.length, 10);
    });

    test('isValidOrangeNumber validates correctly', () {
      expect(OrangeMoneyConfig.isValidOrangeNumber('620123456'), true);
      expect(OrangeMoneyConfig.isValidOrangeNumber('224625000000'), true);
      expect(OrangeMoneyConfig.isValidOrangeNumber('660123456'), false);
    });

    test('mapStatus converts API status correctly', () {
      expect(OrangeMoneyConfig.mapStatus('SUCCESS'), 'completed');
      expect(OrangeMoneyConfig.mapStatus('SUCCESSFUL'), 'completed');
      expect(OrangeMoneyConfig.mapStatus('PENDING'), 'pending');
      expect(OrangeMoneyConfig.mapStatus('FAILED'), 'failed');
      expect(OrangeMoneyConfig.mapStatus('CANCELLED'), 'cancelled');
    });

    test('getErrorMessage returns French messages', () {
      expect(
        OrangeMoneyConfig.getErrorMessage('INSUFFICIENT_FUNDS'),
        contains('insuffisant'),
      );
      expect(
        OrangeMoneyConfig.getErrorMessage('SERVICE_UNAVAILABLE'),
        contains('indisponible'),
      );
    });
  });
}
