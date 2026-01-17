/// Orange Money Guinea configuration
class OrangeMoneyConfig {
  // API Configuration
  static const String apiBaseUrl = 'https://api.orange.com/orange-money-webpay/gn/v1';
  static const String authUrl = 'https://api.orange.com/oauth/v3/token';

  // Guinea-specific settings
  static const String countryCode = 'GN';
  static const String currencyCode = 'GNF';
  static const String countryDialCode = '224';

  // Valid phone number prefixes for Orange Guinea (620-629)
  static const List<String> validPrefixes = [
    '620', '621', '622', '623', '624',
    '625', '626', '627', '628', '629',
  ];

  // USSD codes for Guinea
  static const String ussdMerchantPayment = '*144*4*1*';  // *144*4*1*[code]*[montant]#
  static const String ussdBalance = '*144#';
  static const String ussdTransfer = '*144*1*';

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
  static const int maxPollingAttempts = 60; // 5 minutes at 5 seconds interval

  // Error codes mapping
  static const Map<String, String> errorMessages = {
    'INSUFFICIENT_FUNDS': 'Solde insuffisant sur votre compte Orange Money',
    'INVALID_PIN': 'Code PIN incorrect. Veuillez réessayer.',
    'WRONG_PIN': 'Code PIN incorrect. Veuillez réessayer.',
    'ACCOUNT_LOCKED': 'Votre compte Orange Money est bloqué. Contactez le service client.',
    'ACCOUNT_NOT_FOUND': 'Compte Orange Money non trouvé pour ce numéro',
    'INVALID_AMOUNT': 'Montant invalide. Minimum: 1,000 GNF',
    'LIMIT_EXCEEDED': 'Limite de transaction dépassée',
    'DAILY_LIMIT_EXCEEDED': 'Limite journalière dépassée',
    'SERVICE_UNAVAILABLE': 'Service Orange Money temporairement indisponible',
    'NETWORK_ERROR': 'Erreur de connexion. Vérifiez votre connexion internet.',
    'TIMEOUT': 'La transaction a expiré. Veuillez réessayer.',
    'DUPLICATE_TRANSACTION': 'Cette transaction existe déjà',
    'MERCHANT_NOT_FOUND': 'Code marchand invalide',
    'INVALID_PHONE_NUMBER': 'Numéro de téléphone Orange invalide',
    'TRANSACTION_CANCELLED': 'Transaction annulée',
    'TRANSACTION_DECLINED': 'Transaction refusée',
    'UNKNOWN_ERROR': 'Une erreur est survenue. Veuillez réessayer.',
  };

  // Status mapping from Orange Money API to internal status
  static const Map<String, String> statusMapping = {
    'INITIATED': 'pending',
    'PENDING': 'pending',
    'PROCESSING': 'processing',
    'SUCCESS': 'completed',
    'SUCCESSFUL': 'completed',
    'COMPLETED': 'completed',
    'FAILED': 'failed',
    'FAILURE': 'failed',
    'CANCELLED': 'cancelled',
    'EXPIRED': 'failed',
  };

  /// Get error message in French
  static String getErrorMessage(String code) {
    return errorMessages[code] ?? errorMessages['UNKNOWN_ERROR']!;
  }

  /// Map API status to internal PaymentStatus
  static String mapStatus(String apiStatus) {
    return statusMapping[apiStatus.toUpperCase()] ?? 'pending';
  }

  /// Check if phone number has valid Orange Guinea prefix
  static bool isValidOrangeNumber(String phoneNumber) {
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
