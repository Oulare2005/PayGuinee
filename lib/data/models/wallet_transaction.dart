/// Types de transactions du portefeuille
enum WalletTransactionType {
  deposit,      // Depot depuis mobile money/carte
  withdraw,     // Retrait vers mobile money
  transferIn,   // Reception transfert P2P
  transferOut,  // Envoi transfert P2P
  payment,      // Paiement marchand
  savings,      // Financement epargne
  airtime,      // Achat credit telephone
  bill,         // Paiement facture
}

/// Statuts possibles d'une transaction
enum WalletTransactionStatus {
  pending,
  processing,
  completed,
  failed,
  cancelled,
}

/// Source/destination d'une transaction
enum SourceType {
  orangeMoney,
  mtnMomo,
  card,
  wallet,
}

extension WalletTransactionTypeExtension on WalletTransactionType {
  String get value {
    switch (this) {
      case WalletTransactionType.deposit:
        return 'deposit';
      case WalletTransactionType.withdraw:
        return 'withdraw';
      case WalletTransactionType.transferIn:
        return 'transfer_in';
      case WalletTransactionType.transferOut:
        return 'transfer_out';
      case WalletTransactionType.payment:
        return 'payment';
      case WalletTransactionType.savings:
        return 'savings';
      case WalletTransactionType.airtime:
        return 'airtime';
      case WalletTransactionType.bill:
        return 'bill';
    }
  }

  static WalletTransactionType fromString(String value) {
    switch (value) {
      case 'deposit':
        return WalletTransactionType.deposit;
      case 'withdraw':
        return WalletTransactionType.withdraw;
      case 'transfer_in':
        return WalletTransactionType.transferIn;
      case 'transfer_out':
        return WalletTransactionType.transferOut;
      case 'payment':
        return WalletTransactionType.payment;
      case 'savings':
        return WalletTransactionType.savings;
      case 'airtime':
        return WalletTransactionType.airtime;
      case 'bill':
        return WalletTransactionType.bill;
      default:
        return WalletTransactionType.payment;
    }
  }

  /// Retourne true si la transaction ajoute de l'argent au portefeuille
  bool get isCredit {
    return this == WalletTransactionType.deposit ||
        this == WalletTransactionType.transferIn;
  }

  /// Retourne true si la transaction retire de l'argent du portefeuille
  bool get isDebit {
    return this == WalletTransactionType.withdraw ||
        this == WalletTransactionType.transferOut ||
        this == WalletTransactionType.payment ||
        this == WalletTransactionType.savings ||
        this == WalletTransactionType.airtime ||
        this == WalletTransactionType.bill;
  }
}

extension WalletTransactionStatusExtension on WalletTransactionStatus {
  String get value {
    switch (this) {
      case WalletTransactionStatus.pending:
        return 'pending';
      case WalletTransactionStatus.processing:
        return 'processing';
      case WalletTransactionStatus.completed:
        return 'completed';
      case WalletTransactionStatus.failed:
        return 'failed';
      case WalletTransactionStatus.cancelled:
        return 'cancelled';
    }
  }

  static WalletTransactionStatus fromString(String value) {
    switch (value) {
      case 'pending':
        return WalletTransactionStatus.pending;
      case 'processing':
        return WalletTransactionStatus.processing;
      case 'completed':
        return WalletTransactionStatus.completed;
      case 'failed':
        return WalletTransactionStatus.failed;
      case 'cancelled':
        return WalletTransactionStatus.cancelled;
      default:
        return WalletTransactionStatus.pending;
    }
  }
}

extension SourceTypeExtension on SourceType {
  String get value {
    switch (this) {
      case SourceType.orangeMoney:
        return 'orange_money';
      case SourceType.mtnMomo:
        return 'mtn_momo';
      case SourceType.card:
        return 'card';
      case SourceType.wallet:
        return 'wallet';
    }
  }

  static SourceType fromString(String value) {
    switch (value) {
      case 'orange_money':
        return SourceType.orangeMoney;
      case 'mtn_momo':
        return SourceType.mtnMomo;
      case 'card':
        return SourceType.card;
      case 'wallet':
        return SourceType.wallet;
      default:
        return SourceType.wallet;
    }
  }

  String get displayName {
    switch (this) {
      case SourceType.orangeMoney:
        return 'Orange Money';
      case SourceType.mtnMomo:
        return 'MTN MoMo';
      case SourceType.card:
        return 'Carte bancaire';
      case SourceType.wallet:
        return 'Portefeuille';
    }
  }
}

/// Modele representant une transaction du portefeuille
class WalletTransaction {
  final String id;
  final String walletId;
  final WalletTransactionType type;
  final int amount;
  final String currency;
  final WalletTransactionStatus status;
  final SourceType? sourceType;
  final String? sourceReference;
  final SourceType? destinationType;
  final String? destinationReference;
  final String? description;
  final int fee;
  final int? balanceBefore;
  final int? balanceAfter;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool synced;

  WalletTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    this.currency = 'GNF',
    this.status = WalletTransactionStatus.pending,
    this.sourceType,
    this.sourceReference,
    this.destinationType,
    this.destinationReference,
    this.description,
    this.fee = 0,
    this.balanceBefore,
    this.balanceAfter,
    this.metadata,
    required this.createdAt,
    this.completedAt,
    this.synced = false,
  });

  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    return WalletTransaction(
      id: map['id'] as String,
      walletId: map['wallet_id'] as String,
      type: WalletTransactionTypeExtension.fromString(map['type'] as String),
      amount: map['amount'] as int,
      currency: map['currency'] as String? ?? 'GNF',
      status: WalletTransactionStatusExtension.fromString(
          map['status'] as String? ?? 'pending'),
      sourceType: map['source_type'] != null
          ? SourceTypeExtension.fromString(map['source_type'] as String)
          : null,
      sourceReference: map['source_reference'] as String?,
      destinationType: map['destination_type'] != null
          ? SourceTypeExtension.fromString(map['destination_type'] as String)
          : null,
      destinationReference: map['destination_reference'] as String?,
      description: map['description'] as String?,
      fee: map['fee'] as int? ?? 0,
      balanceBefore: map['balance_before'] as int?,
      balanceAfter: map['balance_after'] as int?,
      metadata: map['metadata'] != null
          ? Map<String, dynamic>.from(map['metadata'] as Map)
          : null,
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
      'wallet_id': walletId,
      'type': type.value,
      'amount': amount,
      'currency': currency,
      'status': status.value,
      'source_type': sourceType?.value,
      'source_reference': sourceReference,
      'destination_type': destinationType?.value,
      'destination_reference': destinationReference,
      'description': description,
      'fee': fee,
      'balance_before': balanceBefore,
      'balance_after': balanceAfter,
      'metadata': metadata,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'synced': synced ? 1 : 0,
    };
  }

  WalletTransaction copyWith({
    String? id,
    String? walletId,
    WalletTransactionType? type,
    int? amount,
    String? currency,
    WalletTransactionStatus? status,
    SourceType? sourceType,
    String? sourceReference,
    SourceType? destinationType,
    String? destinationReference,
    String? description,
    int? fee,
    int? balanceBefore,
    int? balanceAfter,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? synced,
  }) {
    return WalletTransaction(
      id: id ?? this.id,
      walletId: walletId ?? this.walletId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      sourceType: sourceType ?? this.sourceType,
      sourceReference: sourceReference ?? this.sourceReference,
      destinationType: destinationType ?? this.destinationType,
      destinationReference: destinationReference ?? this.destinationReference,
      description: description ?? this.description,
      fee: fee ?? this.fee,
      balanceBefore: balanceBefore ?? this.balanceBefore,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      synced: synced ?? this.synced,
    );
  }

  /// Formatte le montant avec separateurs de milliers
  String get formattedAmount {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  /// Retourne le montant signe (+/-)
  String get signedAmount {
    final prefix = type.isCredit ? '+' : '-';
    return '$prefix$formattedAmount $currency';
  }

  @override
  String toString() {
    return 'WalletTransaction(id: $id, type: $type, amount: $amount, status: $status)';
  }
}
