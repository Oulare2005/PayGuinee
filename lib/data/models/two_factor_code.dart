/// Types de verification 2FA
enum TwoFactorType {
  sms,
  email;

  String get displayName {
    switch (this) {
      case TwoFactorType.sms:
        return 'SMS';
      case TwoFactorType.email:
        return 'Email';
    }
  }
}

/// But de la verification 2FA
enum TwoFactorPurpose {
  login,
  transaction;

  String get displayName {
    switch (this) {
      case TwoFactorPurpose.login:
        return 'Connexion';
      case TwoFactorPurpose.transaction:
        return 'Transaction';
    }
  }
}

/// Modele pour un code de verification 2FA
class TwoFactorCode {
  final String id;
  final String userPhone;
  final String code;
  final TwoFactorType type;
  final TwoFactorPurpose purpose;
  final String? transactionId;
  final DateTime expiresAt;
  final bool verified;
  final int attempts;
  final DateTime createdAt;

  /// Duree de validite d'un code (10 minutes)
  static const Duration codeValidity = Duration(minutes: 10);

  /// Nombre maximum de tentatives
  static const int maxAttempts = 5;

  TwoFactorCode({
    required this.id,
    required this.userPhone,
    required this.code,
    required this.type,
    required this.purpose,
    this.transactionId,
    required this.expiresAt,
    this.verified = false,
    this.attempts = 0,
    required this.createdAt,
  });

  /// Verifier si le code est expire
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Verifier si le nombre max de tentatives est atteint
  bool get isBlocked => attempts >= maxAttempts;

  /// Verifier si le code est valide (non expire, non verifie, non bloque)
  bool get isValid => !isExpired && !verified && !isBlocked;

  /// Temps restant avant expiration
  Duration get timeRemaining {
    final remaining = expiresAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Conversion depuis Map (base de donnees)
  factory TwoFactorCode.fromMap(Map<String, dynamic> map) {
    return TwoFactorCode(
      id: map['id'] as String,
      userPhone: map['user_phone'] as String,
      code: map['code'] as String,
      type: TwoFactorType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => TwoFactorType.sms,
      ),
      purpose: TwoFactorPurpose.values.firstWhere(
        (p) => p.name == map['purpose'],
        orElse: () => TwoFactorPurpose.login,
      ),
      transactionId: map['transaction_id'] as String?,
      expiresAt: DateTime.parse(map['expires_at'] as String),
      verified: (map['verified'] as int?) == 1,
      attempts: (map['attempts'] as int?) ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Conversion vers Map (base de donnees)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_phone': userPhone,
      'code': code,
      'type': type.name,
      'purpose': purpose.name,
      'transaction_id': transactionId,
      'expires_at': expiresAt.toIso8601String(),
      'verified': verified ? 1 : 0,
      'attempts': attempts,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Copier avec modifications
  TwoFactorCode copyWith({
    String? id,
    String? userPhone,
    String? code,
    TwoFactorType? type,
    TwoFactorPurpose? purpose,
    String? transactionId,
    DateTime? expiresAt,
    bool? verified,
    int? attempts,
    DateTime? createdAt,
  }) {
    return TwoFactorCode(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      code: code ?? this.code,
      type: type ?? this.type,
      purpose: purpose ?? this.purpose,
      transactionId: transactionId ?? this.transactionId,
      expiresAt: expiresAt ?? this.expiresAt,
      verified: verified ?? this.verified,
      attempts: attempts ?? this.attempts,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'TwoFactorCode(id: $id, type: ${type.name}, purpose: ${purpose.name}, '
        'verified: $verified, attempts: $attempts, isExpired: $isExpired)';
  }
}
