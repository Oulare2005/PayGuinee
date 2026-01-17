import 'package:flutter_test/flutter_test.dart';
import 'package:pay_guinee/features/payment/providers/mtn_momo_provider.dart';
import 'package:pay_guinee/features/payment/config/mtn_momo_config.dart';
import 'package:pay_guinee/data/models/payment.dart';

void main() {
  late MtnMomoProvider provider;

  setUp(() {
    provider = MtnMomoProvider();
  });

  tearDown(() {
    provider.dispose();
  });

  group('MtnMomoProvider', () {
    test('providerType returns mtnMomo', () {
      expect(provider.providerType, PaymentProvider.mtnMomo);
    });

    test('displayName returns correct value', () {
      expect(provider.displayName, 'MTN Mobile Money');
    });

    test('minAmount returns correct value', () {
      expect(provider.minAmount, MtnMomoConfig.minTransactionAmount);
    });

    test('maxAmount returns correct value', () {
      expect(provider.maxAmount, MtnMomoConfig.maxTransactionAmount);
    });
  });

  group('validatePhoneNumber', () {
    test('validates correct MTN Guinea numbers', () {
      // Valid prefixes: 660-669
      expect(provider.validatePhoneNumber('660000000'), true);
      expect(provider.validatePhoneNumber('661123456'), true);
      expect(provider.validatePhoneNumber('665999999'), true);
      expect(provider.validatePhoneNumber('669111111'), true);
    });

    test('validates with country code', () {
      expect(provider.validatePhoneNumber('224660000000'), true);
      expect(provider.validatePhoneNumber('224665123456'), true);
    });

    test('validates with 00 prefix', () {
      expect(provider.validatePhoneNumber('00224660000000'), true);
    });

    test('rejects invalid prefixes', () {
      // Orange prefixes (620-629)
      expect(provider.validatePhoneNumber('620000000'), false);
      expect(provider.validatePhoneNumber('625123456'), false);

      // Other invalid prefixes
      expect(provider.validatePhoneNumber('670000000'), false);
      expect(provider.validatePhoneNumber('650000000'), false);
    });

    test('rejects invalid length', () {
      expect(provider.validatePhoneNumber('66000000'), false); // Too short
      expect(provider.validatePhoneNumber('6600000000'), false); // Too long
    });
  });

  group('formatPhoneNumber', () {
    test('formats local number to international', () {
      expect(provider.formatPhoneNumber('660000000'), '224660000000');
    });

    test('keeps already international number', () {
      expect(provider.formatPhoneNumber('224660000000'), '224660000000');
    });

    test('handles 00 prefix', () {
      expect(provider.formatPhoneNumber('00224660000000'), '224660000000');
    });

    test('removes non-digit characters', () {
      expect(provider.formatPhoneNumber('+224 660 00 00 00'), '224660000000');
      expect(provider.formatPhoneNumber('660-000-000'), '224660000000');
    });
  });

  group('generateUssdCode', () {
    test('generates correct USSD code', () {
      final request = PaymentRequest(
        saleId: 'sale-123',
        amount: 10000,
        provider: PaymentProvider.mtnMomo,
        method: PaymentMethod.ussd,
        merchantCode: 'MERCH001',
      );

      final ussdCode = provider.generateUssdCode(request);

      expect(ussdCode, '*156*1*MERCH001*10000#');
    });

    test('generates USSD code without merchant code', () {
      final request = PaymentRequest(
        saleId: 'sale-123',
        amount: 5000,
        provider: PaymentProvider.mtnMomo,
        method: PaymentMethod.ussd,
      );

      final ussdCode = provider.generateUssdCode(request);

      expect(ussdCode, '*156*1**5000#');
    });
  });

  group('getErrorMessage', () {
    test('returns correct French error messages', () {
      expect(
        provider.getErrorMessage('INSUFFICIENT_BALANCE'),
        contains('Solde insuffisant'),
      );
      expect(
        provider.getErrorMessage('PAYER_NOT_FOUND'),
        contains('non trouvé'),
      );
      expect(
        provider.getErrorMessage('PAYER_LIMIT_REACHED'),
        contains('Limite'),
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

// Tests for MtnMomoConfig
void configTests() {
  group('MtnMomoConfig', () {
    test('validPrefixes contains all MTN Guinea prefixes', () {
      expect(MtnMomoConfig.validPrefixes, contains('660'));
      expect(MtnMomoConfig.validPrefixes, contains('669'));
      expect(MtnMomoConfig.validPrefixes.length, 10);
    });

    test('isValidMtnNumber validates correctly', () {
      expect(MtnMomoConfig.isValidMtnNumber('660123456'), true);
      expect(MtnMomoConfig.isValidMtnNumber('224665000000'), true);
      expect(MtnMomoConfig.isValidMtnNumber('620123456'), false);
    });

    test('mapStatus converts API status correctly', () {
      expect(MtnMomoConfig.mapStatus('SUCCESSFUL'), 'completed');
      expect(MtnMomoConfig.mapStatus('PENDING'), 'pending');
      expect(MtnMomoConfig.mapStatus('FAILED'), 'failed');
      expect(MtnMomoConfig.mapStatus('ONGOING'), 'processing');
    });

    test('getErrorMessage returns French messages', () {
      expect(
        MtnMomoConfig.getErrorMessage('INSUFFICIENT_BALANCE'),
        contains('insuffisant'),
      );
      expect(
        MtnMomoConfig.getErrorMessage('SERVICE_UNAVAILABLE'),
        contains('indisponible'),
      );
    });
  });
}
