import 'dart:convert';

/// Payment provider enum
enum PaymentProvider {
  orangeMoney('orange_money', 'Orange Money'),
  mtnMomo('mtn_momo', 'MTN Mobile Money');

  final String value;
  final String displayName;

  const PaymentProvider(this.value, this.displayName);

  static PaymentProvider fromString(String value) {
    return PaymentProvider.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentProvider.orangeMoney,
    );
  }
}

/// Payment status enum
enum PaymentStatus {
  pending('pending', 'En attente'),
  processing('processing', 'En cours'),
  completed('completed', 'Complété'),
  failed('failed', 'Échoué'),
  cancelled('cancelled', 'Annulé');

  final String value;
  final String displayName;

  const PaymentStatus(this.value, this.displayName);

  static PaymentStatus fromString(String value) {
    return PaymentStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentStatus.pending,
    );
  }

  bool get isTerminal =>
      this == PaymentStatus.completed ||
      this == PaymentStatus.failed ||
      this == PaymentStatus.cancelled;
}

/// Payment method enum
enum PaymentMethod {
  qr('qr', 'QR Code'),
  ussd('ussd', 'USSD'),
  push('push', 'Notification Push');

  final String value;
  final String displayName;

  const PaymentMethod(this.value, this.displayName);

  static PaymentMethod fromString(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => PaymentMethod.ussd,
    );
  }
}

/// Payment model
class Payment {
  final String id;
  final String saleId;
  final PaymentProvider provider;
  final String? providerTxId;
  final int amount;
  final String currency;
  final PaymentStatus status;
  final PaymentMethod paymentMethod;
  final String? phoneNumber;
  final String? errorCode;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool synced;

  Payment({
    required this.id,
    required this.saleId,
    required this.provider,
    this.providerTxId,
    required this.amount,
    this.currency = 'GNF',
    this.status = PaymentStatus.pending,
    required this.paymentMethod,
    this.phoneNumber,
    this.errorCode,
    this.errorMessage,
    required this.createdAt,
    this.completedAt,
    this.synced = false,
  });

  /// Create from database map
  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as String,
      saleId: map['sale_id'] as String,
      provider: PaymentProvider.fromString(map['provider'] as String),
      providerTxId: map['provider_tx_id'] as String?,
      amount: map['amount'] as int,
      currency: map['currency'] as String? ?? 'GNF',
      status: PaymentStatus.fromString(map['status'] as String? ?? 'pending'),
      paymentMethod: PaymentMethod.fromString(map['payment_method'] as String),
      phoneNumber: map['phone_number'] as String?,
      errorCode: map['error_code'] as String?,
      errorMessage: map['error_message'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      synced: (map['synced'] as int? ?? 0) == 1,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'provider': provider.value,
      'provider_tx_id': providerTxId,
      'amount': amount,
      'currency': currency,
      'status': status.value,
      'payment_method': paymentMethod.value,
      'phone_number': phoneNumber,
      'error_code': errorCode,
      'error_message': errorMessage,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'synced': synced ? 1 : 0,
    };
  }

  /// Create from JSON
  factory Payment.fromJson(String source) =>
      Payment.fromMap(json.decode(source) as Map<String, dynamic>);

  /// Convert to JSON
  String toJson() => json.encode(toMap());

  /// Create a copy with updated fields
  Payment copyWith({
    String? id,
    String? saleId,
    PaymentProvider? provider,
    String? providerTxId,
    int? amount,
    String? currency,
    PaymentStatus? status,
    PaymentMethod? paymentMethod,
    String? phoneNumber,
    String? errorCode,
    String? errorMessage,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? synced,
  }) {
    return Payment(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      provider: provider ?? this.provider,
      providerTxId: providerTxId ?? this.providerTxId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      errorCode: errorCode ?? this.errorCode,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      synced: synced ?? this.synced,
    );
  }

  /// Formatted amount with currency
  String get formattedAmount => '$amount $currency';

  /// Check if payment is successful
  bool get isSuccessful => status == PaymentStatus.completed;

  /// Check if payment can be retried
  bool get canRetry =>
      status == PaymentStatus.failed || status == PaymentStatus.cancelled;

  @override
  String toString() {
    return 'Payment(id: $id, saleId: $saleId, provider: ${provider.displayName}, '
        'amount: $formattedAmount, status: ${status.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Payment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Payment request for initiating a payment
class PaymentRequest {
  final String saleId;
  final int amount;
  final String currency;
  final PaymentProvider provider;
  final PaymentMethod method;
  final String? phoneNumber;
  final String? merchantCode;
  final String? description;

  PaymentRequest({
    required this.saleId,
    required this.amount,
    this.currency = 'GNF',
    required this.provider,
    required this.method,
    this.phoneNumber,
    this.merchantCode,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'sale_id': saleId,
      'amount': amount,
      'currency': currency,
      'provider': provider.value,
      'method': method.value,
      'phone_number': phoneNumber,
      'merchant_code': merchantCode,
      'description': description,
    };
  }
}

/// Payment result from provider
class PaymentResult {
  final bool success;
  final String? transactionId;
  final String? providerTxId;
  final PaymentStatus status;
  final String? errorCode;
  final String? errorMessage;
  final Map<String, dynamic>? metadata;

  PaymentResult({
    required this.success,
    this.transactionId,
    this.providerTxId,
    required this.status,
    this.errorCode,
    this.errorMessage,
    this.metadata,
  });

  factory PaymentResult.success({
    required String transactionId,
    String? providerTxId,
    Map<String, dynamic>? metadata,
  }) {
    return PaymentResult(
      success: true,
      transactionId: transactionId,
      providerTxId: providerTxId,
      status: PaymentStatus.processing,
      metadata: metadata,
    );
  }

  factory PaymentResult.failure({
    required String errorCode,
    required String errorMessage,
  }) {
    return PaymentResult(
      success: false,
      status: PaymentStatus.failed,
      errorCode: errorCode,
      errorMessage: errorMessage,
    );
  }
}

/// Status check result
class PaymentStatusResult {
  final PaymentStatus status;
  final String? providerTxId;
  final String? errorCode;
  final String? errorMessage;
  final DateTime? completedAt;

  PaymentStatusResult({
    required this.status,
    this.providerTxId,
    this.errorCode,
    this.errorMessage,
    this.completedAt,
  });
}
