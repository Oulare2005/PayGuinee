import '../../../data/models/payment.dart';

/// Abstract interface for payment providers
/// All payment providers (Orange Money, MTN MoMo) must implement this interface
abstract class PaymentProviderInterface {
  /// Get the provider type
  PaymentProvider get providerType;

  /// Get provider display name
  String get displayName;

  /// Get provider icon asset path
  String get iconAsset;

  /// Check if the provider is available on this device
  /// This may check for SIM card presence, network connectivity, etc.
  Future<bool> isAvailable();

  /// Initiate a payment request
  /// Returns a PaymentResult indicating success/failure and transaction details
  Future<PaymentResult> initiatePayment(PaymentRequest request);

  /// Check the status of an existing transaction
  /// Used for polling transaction status
  Future<PaymentStatusResult> checkStatus(String transactionId);

  /// Generate USSD code for manual payment
  /// Returns the USSD string to dial
  String generateUssdCode(PaymentRequest request);

  /// Validate a phone number for this provider
  /// Checks if the phone number matches the provider's prefix format
  bool validatePhoneNumber(String phoneNumber);

  /// Get supported payment methods for this provider
  List<PaymentMethod> get supportedMethods;

  /// Get minimum transaction amount in GNF
  int get minAmount;

  /// Get maximum transaction amount in GNF
  int get maxAmount;

  /// Format a phone number for this provider
  /// Handles different input formats and normalizes to provider format
  String formatPhoneNumber(String phoneNumber);

  /// Get user-friendly error message for a given error code
  String getErrorMessage(String errorCode);
}

/// Base class with common functionality for payment providers
abstract class BasePaymentProvider implements PaymentProviderInterface {
  @override
  List<PaymentMethod> get supportedMethods => [
        PaymentMethod.qr,
        PaymentMethod.ussd,
        PaymentMethod.push,
      ];

  @override
  int get minAmount => 1000; // Minimum 1000 GNF

  @override
  int get maxAmount => 50000000; // Maximum 50 million GNF

  /// Validate amount is within limits
  bool validateAmount(int amount) {
    return amount >= minAmount && amount <= maxAmount;
  }

  /// Normalize phone number to standard format
  /// Accepts: 620000000, 224620000000, +224620000000
  /// Returns: 224620000000
  @override
  String formatPhoneNumber(String phoneNumber) {
    // Remove all non-digit characters
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

    // Handle different formats
    if (cleaned.startsWith('224')) {
      return cleaned;
    } else if (cleaned.startsWith('00224')) {
      return cleaned.substring(2);
    } else if (cleaned.length == 9 && cleaned.startsWith('6')) {
      return '224$cleaned';
    }

    return cleaned;
  }

  /// Base error messages in French
  static const Map<String, String> baseErrorMessages = {
    'NETWORK_ERROR': 'Erreur de connexion réseau. Veuillez réessayer.',
    'TIMEOUT': 'La demande a expiré. Veuillez réessayer.',
    'INVALID_AMOUNT': 'Montant invalide.',
    'INVALID_PHONE': 'Numéro de téléphone invalide.',
    'SERVICE_UNAVAILABLE': 'Service temporairement indisponible.',
    'UNKNOWN_ERROR': 'Une erreur inattendue s\'est produite.',
  };

  @override
  String getErrorMessage(String errorCode) {
    return baseErrorMessages[errorCode] ?? baseErrorMessages['UNKNOWN_ERROR']!;
  }
}
