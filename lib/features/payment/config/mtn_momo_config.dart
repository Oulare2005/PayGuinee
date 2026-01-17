/// MTN Mobile Money Guinea configuration
class MtnMomoConfig {
  // API Configuration (GSMA MoMo API)
  static const String apiBaseUrl = 'https://proxy.momoapi.mtn.com';
  static const String sandboxUrl = 'https://sandbox.momoapi.mtn.com';
  static const String collectionPath = '/collection/v1_0';

  // Guinea-specific settings
  static const String countryCode = 'GN';
  static const String currencyCode = 'GNF';
  static const String countryDialCode = '224';

  // Valid phone number prefixes for MTN Guinea (660-669)
  static const List<String> validPrefixes = [
    '660', '661', '662', '663', '664',
    '665', '666', '667', '668', '669',
  ];

  // USSD codes for Guinea
  static const String ussdMerchantPayment = '*156*1*';  // *156*1*[code]*[montant]#
  static const String ussdBalance = '*156#';
  static const String ussdTransfer = '*156*1*';

  // Transaction limits (in GNF)
  static const int minTransactionAmount = 1000;
  static const int maxTransactionAmount = 50000000;  // 50 million GNF
  static const int dailyTransactionLimit = 100000000; // 100 million GNF

  // Timeout settings
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration statusCheckTimeout = Duration(seconds: 10);
  static const Duration transactionTimeout = Duration(minutes: 5);

  // Polling configuration
  static const Duration statusPollingInterval = Duration(seconds: 5);
  static const int maxPollingAttempts = 60;

  // Error codes mapping (GSMA standard + MTN specific)
  static const Map<String, String> errorMessages = {
    'INSUFFICIENT_BALANCE': 'Solde insuffisant sur votre compte MTN MoMo',
    'NOT_ALLOWED': 'Transaction non autorisée',
    'NOT_ALLOWED_TARGET_ENVIRONMENT': 'Environnement cible non autorisé',
    'INVALID_CALLBACK_URL_HOST': 'URL de callback invalide',
    'INVALID_CURRENCY': 'Devise invalide',
    'PAYER_NOT_FOUND': 'Numéro MTN MoMo non trouvé',
    'PAYEE_NOT_ALLOWED_TO_RECEIVE': 'Le destinataire ne peut pas recevoir',
    'NOT_ENOUGH_FUNDS': 'Solde insuffisant',
    'PAYER_LIMIT_REACHED': 'Limite de transaction atteinte',
    'PAYEE_NOT_FOUND': 'Bénéficiaire non trouvé',
    'INTERNAL_PROCESSING_ERROR': 'Erreur de traitement interne',
    'SERVICE_UNAVAILABLE': 'Service MTN MoMo temporairement indisponible',
    'TRANSACTION_CANCELLED': 'Transaction annulée par l\'utilisateur',
    'TRANSACTION_TIMEOUT': 'La transaction a expiré',
    'RESOURCE_NOT_FOUND': 'Transaction non trouvée',
    'APPROVAL_REJECTED': 'Transaction refusée',
    'EXPIRED': 'Transaction expirée',
    'NETWORK_ERROR': 'Erreur de connexion. Vérifiez votre connexion internet.',
    'TIMEOUT': 'La transaction a expiré. Veuillez réessayer.',
    'INVALID_PHONE_NUMBER': 'Numéro de téléphone MTN invalide',
    'UNKNOWN_ERROR': 'Une erreur est survenue. Veuillez réessayer.',
  };

  // Status mapping from MTN MoMo API to internal status
  static const Map<String, String> statusMapping = {
    'PENDING': 'pending',
    'SUCCESSFUL': 'completed',
    'FAILED': 'failed',
    'REJECTED': 'failed',
    'TIMEOUT': 'failed',
    'ONGOING': 'processing',
  };

  /// Get error message in French
  static String getErrorMessage(String code) {
    return errorMessages[code] ?? errorMessages['UNKNOWN_ERROR']!;
  }

  /// Map API status to internal PaymentStatus
  static String mapStatus(String apiStatus) {
    return statusMapping[apiStatus.toUpperCase()] ?? 'pending';
  }

  /// Check if phone number has valid MTN Guinea prefix
  static bool isValidMtnNumber(String phoneNumber) {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    String local;

    if (cleaned.startsWith('224')) {
      local = cleaned.substring(3);
    } else if (cleaned.startsWith('00224')) {
      local = cleaned.substring(5);
    } else {
      local = cleaned;
    }

    if (local.length != 9) return false;

    final prefix = local.substring(0, 3);
    return validPrefixes.contains(prefix);
  }
}
