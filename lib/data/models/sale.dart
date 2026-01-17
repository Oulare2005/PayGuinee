import 'dart:convert';

/// Sale status enum
enum SaleStatus {
  pending('pending', 'En attente'),
  completed('completed', 'Complété'),
  cancelled('cancelled', 'Annulé');

  final String value;
  final String displayName;

  const SaleStatus(this.value, this.displayName);

  static SaleStatus fromString(String value) {
    return SaleStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SaleStatus.pending,
    );
  }
}

/// Sale model
class Sale {
  final String id;
  final String merchantId;
  final int amount;
  final String currency;
  final String? description;
  final SaleStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool synced;

  Sale({
    required this.id,
    required this.merchantId,
    required this.amount,
    this.currency = 'GNF',
    this.description,
    this.status = SaleStatus.pending,
    required this.createdAt,
    this.completedAt,
    this.synced = false,
  });

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as String,
      merchantId: map['merchant_id'] as String,
      amount: map['amount'] as int,
      currency: map['currency'] as String? ?? 'GNF',
      description: map['description'] as String?,
      status: SaleStatus.fromString(map['status'] as String? ?? 'pending'),
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      synced: (map['synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'merchant_id': merchantId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'synced': synced ? 1 : 0,
    };
  }

  factory Sale.fromJson(String source) =>
      Sale.fromMap(json.decode(source) as Map<String, dynamic>);

  String toJson() => json.encode(toMap());

  Sale copyWith({
    String? id,
    String? merchantId,
    int? amount,
    String? currency,
    String? description,
    SaleStatus? status,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? synced,
  }) {
    return Sale(
      id: id ?? this.id,
      merchantId: merchantId ?? this.merchantId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      synced: synced ?? this.synced,
    );
  }

  String get formattedAmount => '$amount $currency';

  @override
  String toString() {
    return 'Sale(id: $id, amount: $formattedAmount, status: ${status.displayName})';
  }
}
