import '../../data/models/payment.dart';

/// Base payment exception
class PaymentException implements Exception {
  final String code;
  final String message;
  final dynamic originalError;

  PaymentException({
    required this.code,
    required this.message,
    this.originalError,
  });

  @override
  String toString() => 'PaymentException($code): $message';
}

/// Network-related payment exception
class NetworkPaymentException extends PaymentException {
  final int? statusCode;
  final String? responseBody;

  NetworkPaymentException({
    String code = 'NETWORK_ERROR',
    String message = 'Erreur de connexion réseau. Veuillez vérifier votre connexion internet.',
    this.statusCode,
    this.responseBody,
    dynamic originalError,
  }) : super(
          code: code,
          message: message,
          originalError: originalError,
        );

  factory NetworkPaymentException.timeout() {
    return NetworkPaymentException(
      code: 'TIMEOUT',
      message: 'La connexion a expiré. Veuillez réessayer.',
    );
  }

  factory NetworkPaymentException.noInternet() {
    return NetworkPaymentException(
      code: 'NO_INTERNET',
      message: 'Pas de connexion internet. Veuillez vérifier votre connexion.',
    );
  }

  factory NetworkPaymentException.serverError(int statusCode) {
    return NetworkPaymentException(
      code: 'SERVER_ERROR',
      message: 'Erreur du serveur ($statusCode). Veuillez réessayer plus tard.',
      statusCode: statusCode,
    );
  }
}

/// Insufficient funds exception
class InsufficientFundsException extends PaymentException {
  final int requiredAmount;
  final int? availableBalance;
  final PaymentProvider? provider;

  InsufficientFundsException({
    required this.requiredAmount,
    this.availableBalance,
    this.provider,
  }) : super(
          code: 'INSUFFICIENT_FUNDS',
          message: _buildMessage(provider, requiredAmount, availableBalance),
        );

  static String _buildMessage(
    PaymentProvider? provider,
    int requiredAmount,
    int? availableBalance,
  ) {
    final providerName = provider?.displayName ?? 'Mobile Money';
    if (availableBalance != null) {
      return 'Solde insuffisant sur votre compte $providerName. '
          'Montant requis: $requiredAmount GNF, Solde disponible: $availableBalance GNF';
    }
    return 'Solde insuffisant sur votre compte $providerName pour effectuer ce paiement de $requiredAmount GNF';
  }
}

/// Invalid phone number exception
class InvalidPhoneNumberException extends PaymentException {
  final String phoneNumber;
  final PaymentProvider provider;

  InvalidPhoneNumberException({
    required this.phoneNumber,
    required this.provider,
  }) : super(
          code: 'INVALID_PHONE_NUMBER',
          message: _buildMessage(phoneNumber, provider),
        );

  static String _buildMessage(String phoneNumber, PaymentProvider provider) {
    final providerName = provider.displayName;
    switch (provider) {
      case PaymentProvider.orangeMoney:
        return 'Le numéro $phoneNumber n\'est pas un numéro Orange Money valide. '
            'Les numéros Orange Guinée commencent par 620 à 629.';
      case PaymentProvider.mtnMomo:
        return 'Le numéro $phoneNumber n\'est pas un numéro MTN MoMo valide. '
            'Les numéros MTN Guinée commencent par 660 à 669.';
    }
  }
}

/// Payment timeout exception
class PaymentTimeoutException extends PaymentException {
  final Duration timeout;
  final String? transactionId;

  PaymentTimeoutException({
    required this.timeout,
    this.transactionId,
  }) : super(
          code: 'PAYMENT_TIMEOUT',
          message: 'Le délai de paiement a expiré après ${timeout.inMinutes} minutes. '
              'Veuillez réessayer.',
        );
}

/// Invalid amount exception
class InvalidAmountException extends PaymentException {
  final int amount;
  final int minAmount;
  final int maxAmount;

  InvalidAmountException({
    required this.amount,
    required this.minAmount,
    required this.maxAmount,
  }) : super(
          code: 'INVALID_AMOUNT',
          message: _buildMessage(amount, minAmount, maxAmount),
        );

  static String _buildMessage(int amount, int minAmount, int maxAmount) {
    if (amount < minAmount) {
      return 'Le montant $amount GNF est inférieur au minimum autorisé de $minAmount GNF';
    }
    if (amount > maxAmount) {
      return 'Le montant $amount GNF dépasse le maximum autorisé de $maxAmount GNF';
    }
    return 'Montant invalide: $amount GNF';
  }
}

/// PIN error exception
class InvalidPinException extends PaymentException {
  final int? attemptsRemaining;

  InvalidPinException({
    this.attemptsRemaining,
  }) : super(
          code: 'INVALID_PIN',
          message: _buildMessage(attemptsRemaining),
        );

  static String _buildMessage(int? attemptsRemaining) {
    if (attemptsRemaining != null && attemptsRemaining > 0) {
      return 'Code PIN incorrect. Il vous reste $attemptsRemaining tentative(s).';
    }
    return 'Code PIN incorrect. Veuillez réessayer.';
  }
}

/// Account blocked exception
class AccountBlockedException extends PaymentException {
  final PaymentProvider? provider;
  final String? reason;

  AccountBlockedException({
    this.provider,
    this.reason,
  }) : super(
          code: 'ACCOUNT_BLOCKED',
          message: _buildMessage(provider, reason),
        );

  static String _buildMessage(PaymentProvider? provider, String? reason) {
    final providerName = provider?.displayName ?? 'Mobile Money';
    final base = 'Votre compte $providerName est bloqué.';
    if (reason != null) {
      return '$base Raison: $reason. Contactez le service client.';
    }
    return '$base Veuillez contacter le service client.';
  }
}

/// Transaction declined exception
class TransactionDeclinedException extends PaymentException {
  final String? reason;

  TransactionDeclinedException({
    this.reason,
  }) : super(
          code: 'TRANSACTION_DECLINED',
          message: reason ?? 'La transaction a été refusée. Veuillez réessayer.',
        );
}

/// Daily limit exceeded exception
class DailyLimitExceededException extends PaymentException {
  final int? dailyLimit;
  final int? usedAmount;

  DailyLimitExceededException({
    this.dailyLimit,
    this.usedAmount,
  }) : super(
          code: 'DAILY_LIMIT_EXCEEDED',
          message: _buildMessage(dailyLimit, usedAmount),
        );

  static String _buildMessage(int? dailyLimit, int? usedAmount) {
    if (dailyLimit != null && usedAmount != null) {
      final remaining = dailyLimit - usedAmount;
      return 'Limite journalière dépassée. '
          'Montant restant disponible aujourd\'hui: $remaining GNF';
    }
    return 'Vous avez atteint votre limite de transactions journalière.';
  }
}

/// Merchant not found exception
class MerchantNotFoundException extends PaymentException {
  final String? merchantCode;

  MerchantNotFoundException({
    this.merchantCode,
  }) : super(
          code: 'MERCHANT_NOT_FOUND',
          message: merchantCode != null
              ? 'Le code marchand $merchantCode est invalide ou introuvable.'
              : 'Code marchand invalide ou introuvable.',
        );
}

/// Service unavailable exception
class ServiceUnavailableException extends PaymentException {
  final PaymentProvider? provider;
  final DateTime? estimatedRecovery;

  ServiceUnavailableException({
    this.provider,
    this.estimatedRecovery,
  }) : super(
          code: 'SERVICE_UNAVAILABLE',
          message: _buildMessage(provider, estimatedRecovery),
        );

  static String _buildMessage(
    PaymentProvider? provider,
    DateTime? estimatedRecovery,
  ) {
    final providerName = provider?.displayName ?? 'Le service de paiement';
    final base = '$providerName est temporairement indisponible.';
    if (estimatedRecovery != null) {
      return '$base Veuillez réessayer après ${estimatedRecovery.hour}:${estimatedRecovery.minute}.';
    }
    return '$base Veuillez réessayer dans quelques instants.';
  }
}

/// User cancelled exception
class UserCancelledException extends PaymentException {
  UserCancelledException()
      : super(
          code: 'USER_CANCELLED',
          message: 'Paiement annulé par l\'utilisateur.',
        );
}

/// Helper to convert error codes to exceptions
PaymentException parsePaymentError(String code, {String? message, PaymentProvider? provider}) {
  switch (code.toUpperCase()) {
    case 'INSUFFICIENT_FUNDS':
    case 'INSUFFICIENT_BALANCE':
    case 'NOT_ENOUGH_FUNDS':
      return InsufficientFundsException(
        requiredAmount: 0,
        provider: provider,
      );

    case 'INVALID_PIN':
    case 'WRONG_PIN':
      return InvalidPinException();

    case 'ACCOUNT_BLOCKED':
    case 'ACCOUNT_LOCKED':
      return AccountBlockedException(provider: provider);

    case 'PAYER_NOT_FOUND':
    case 'ACCOUNT_NOT_FOUND':
    case 'INVALID_PHONE_NUMBER':
      return PaymentException(
        code: code,
        message: message ?? 'Compte non trouvé pour ce numéro',
      );

    case 'LIMIT_EXCEEDED':
    case 'DAILY_LIMIT_EXCEEDED':
    case 'PAYER_LIMIT_REACHED':
      return DailyLimitExceededException();

    case 'SERVICE_UNAVAILABLE':
    case 'INTERNAL_PROCESSING_ERROR':
      return ServiceUnavailableException(provider: provider);

    case 'TIMEOUT':
    case 'TRANSACTION_TIMEOUT':
    case 'EXPIRED':
      return PaymentTimeoutException(timeout: const Duration(minutes: 5));

    case 'TRANSACTION_CANCELLED':
    case 'USER_CANCELLED':
      return UserCancelledException();

    case 'TRANSACTION_DECLINED':
    case 'APPROVAL_REJECTED':
      return TransactionDeclinedException(reason: message);

    case 'MERCHANT_NOT_FOUND':
      return MerchantNotFoundException();

    case 'NETWORK_ERROR':
      return NetworkPaymentException();

    default:
      return PaymentException(
        code: code,
        message: message ?? 'Une erreur est survenue. Veuillez réessayer.',
      );
  }
}
