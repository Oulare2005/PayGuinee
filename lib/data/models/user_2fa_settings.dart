/// Parametres 2FA d'un utilisateur
class User2FASettings {
  final String id;
  final String userPhone;
  final String? email;
  final bool smsEnabled;
  final bool emailEnabled;
  final bool biometricEnabled;
  final int transactionThreshold;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Seuil par defaut pour verification transaction (500 000 GNF)
  static const int defaultTransactionThreshold = 500000;

  User2FASettings({
    required this.id,
    required this.userPhone,
    this.email,
    this.smsEnabled = true,
    this.emailEnabled = true,
    this.biometricEnabled = false,
    this.transactionThreshold = defaultTransactionThreshold,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Verifier si au moins une methode 2FA est activee
  bool get hasAnyMethodEnabled => smsEnabled || emailEnabled || biometricEnabled;

  /// Verifier si l'email est configure et active
  bool get isEmailConfigured => email != null && email!.isNotEmpty && emailEnabled;

  /// Verifier si la verification email peut etre utilisee
  bool get canUseEmail => email != null && email!.isNotEmpty;

  /// Nombre de methodes 2FA activees
  int get enabledMethodsCount {
    int count = 0;
    if (smsEnabled) count++;
    if (emailEnabled && canUseEmail) count++;
    if (biometricEnabled) count++;
    return count;
  }

  /// Conversion depuis Map (base de donnees)
  factory User2FASettings.fromMap(Map<String, dynamic> map) {
    return User2FASettings(
      id: map['id'] as String,
      userPhone: map['user_phone'] as String,
      email: map['email'] as String?,
      smsEnabled: (map['sms_enabled'] as int?) == 1,
      emailEnabled: (map['email_enabled'] as int?) == 1,
      biometricEnabled: (map['biometric_enabled'] as int?) == 1,
      transactionThreshold: (map['transaction_threshold'] as int?) ?? defaultTransactionThreshold,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Conversion vers Map (base de donnees)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_phone': userPhone,
      'email': email,
      'sms_enabled': smsEnabled ? 1 : 0,
      'email_enabled': emailEnabled ? 1 : 0,
      'biometric_enabled': biometricEnabled ? 1 : 0,
      'transaction_threshold': transactionThreshold,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Copier avec modifications
  User2FASettings copyWith({
    String? id,
    String? userPhone,
    String? email,
    bool? smsEnabled,
    bool? emailEnabled,
    bool? biometricEnabled,
    int? transactionThreshold,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User2FASettings(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      email: email ?? this.email,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      transactionThreshold: transactionThreshold ?? this.transactionThreshold,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  /// Creer des parametres par defaut pour un utilisateur
  factory User2FASettings.defaultSettings(String userPhone, {String? email}) {
    final now = DateTime.now();
    return User2FASettings(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userPhone: userPhone,
      email: email,
      smsEnabled: true,
      emailEnabled: true,
      biometricEnabled: false,
      transactionThreshold: defaultTransactionThreshold,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  String toString() {
    return 'User2FASettings(userPhone: $userPhone, sms: $smsEnabled, '
        'email: $emailEnabled, biometric: $biometricEnabled, '
        'threshold: $transactionThreshold)';
  }
}
