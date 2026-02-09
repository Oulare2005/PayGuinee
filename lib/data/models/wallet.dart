/// Modele representant un portefeuille utilisateur
class Wallet {
  final String id;
  final String userPhone;
  final int balance;
  final String currency;
  final bool isActive;
  final String? pinHash;
  final DateTime createdAt;
  final DateTime updatedAt;

  Wallet({
    required this.id,
    required this.userPhone,
    this.balance = 0,
    this.currency = 'GNF',
    this.isActive = true,
    this.pinHash,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'] as String,
      userPhone: map['user_phone'] as String,
      balance: map['balance'] as int? ?? 0,
      currency: map['currency'] as String? ?? 'GNF',
      isActive: (map['is_active'] as int? ?? 1) == 1,
      pinHash: map['pin_hash'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_phone': userPhone,
      'balance': balance,
      'currency': currency,
      'is_active': isActive ? 1 : 0,
      'pin_hash': pinHash,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Wallet copyWith({
    String? id,
    String? userPhone,
    int? balance,
    String? currency,
    bool? isActive,
    String? pinHash,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      isActive: isActive ?? this.isActive,
      pinHash: pinHash ?? this.pinHash,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Formatte le solde avec separateurs de milliers
  String get formattedBalance {
    return balance.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  /// Formatte le solde avec devise
  String get formattedBalanceWithCurrency => '$formattedBalance $currency';

  @override
  String toString() {
    return 'Wallet(id: $id, userPhone: $userPhone, balance: $balance, currency: $currency)';
  }
}
