import '../db/app_database.dart';
import '../models/two_factor_code.dart';
import '../models/user_2fa_settings.dart';

/// Repository pour gerer les codes 2FA et les parametres
class TwoFactorRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ========== Codes 2FA ==========

  /// Creer un nouveau code 2FA
  Future<TwoFactorCode> createCode({
    required String userPhone,
    required String code,
    required TwoFactorType type,
    required TwoFactorPurpose purpose,
    String? transactionId,
  }) async {
    final db = await _db.database;
    final now = DateTime.now();

    final twoFactorCode = TwoFactorCode(
      id: now.millisecondsSinceEpoch.toString(),
      userPhone: userPhone,
      code: code,
      type: type,
      purpose: purpose,
      transactionId: transactionId,
      expiresAt: now.add(TwoFactorCode.codeValidity),
      verified: false,
      attempts: 0,
      createdAt: now,
    );

    await db.insert('two_factor_codes', twoFactorCode.toMap());
    return twoFactorCode;
  }

  /// Obtenir un code valide pour un utilisateur et un type
  Future<TwoFactorCode?> getValidCode(
    String userPhone,
    TwoFactorType type,
    TwoFactorPurpose purpose,
  ) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();

    final results = await db.query(
      'two_factor_codes',
      where: 'user_phone = ? AND type = ? AND purpose = ? AND verified = 0 AND expires_at > ?',
      whereArgs: [userPhone, type.name, purpose.name, now],
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (results.isEmpty) return null;
    return TwoFactorCode.fromMap(results.first);
  }

  /// Obtenir un code par ID
  Future<TwoFactorCode?> getCodeById(String codeId) async {
    final db = await _db.database;
    final results = await db.query(
      'two_factor_codes',
      where: 'id = ?',
      whereArgs: [codeId],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return TwoFactorCode.fromMap(results.first);
  }

  /// Marquer un code comme verifie
  Future<void> markVerified(String codeId) async {
    final db = await _db.database;
    await db.update(
      'two_factor_codes',
      {'verified': 1},
      where: 'id = ?',
      whereArgs: [codeId],
    );
  }

  /// Incrementer le nombre de tentatives
  Future<void> incrementAttempts(String codeId) async {
    final db = await _db.database;
    await db.rawUpdate(
      'UPDATE two_factor_codes SET attempts = attempts + 1 WHERE id = ?',
      [codeId],
    );
  }

  /// Nettoyer les codes expires
  Future<int> cleanExpiredCodes() async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    return await db.delete(
      'two_factor_codes',
      where: 'expires_at < ? OR verified = 1',
      whereArgs: [now],
    );
  }

  /// Invalider tous les codes precedents pour un utilisateur/type
  Future<void> invalidatePreviousCodes(
    String userPhone,
    TwoFactorType type,
    TwoFactorPurpose purpose,
  ) async {
    final db = await _db.database;
    await db.delete(
      'two_factor_codes',
      where: 'user_phone = ? AND type = ? AND purpose = ? AND verified = 0',
      whereArgs: [userPhone, type.name, purpose.name],
    );
  }

  // ========== Parametres 2FA ==========

  /// Obtenir les parametres 2FA d'un utilisateur
  Future<User2FASettings?> getSettings(String userPhone) async {
    final db = await _db.database;
    final results = await db.query(
      'user_2fa_settings',
      where: 'user_phone = ?',
      whereArgs: [userPhone],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return User2FASettings.fromMap(results.first);
  }

  /// Obtenir ou creer les parametres 2FA
  Future<User2FASettings> getOrCreateSettings(String userPhone, {String? email}) async {
    var settings = await getSettings(userPhone);

    if (settings == null) {
      settings = User2FASettings.defaultSettings(userPhone, email: email);
      await _saveSettings(settings);
    }

    return settings;
  }

  /// Sauvegarder les parametres 2FA
  Future<void> _saveSettings(User2FASettings settings) async {
    final db = await _db.database;
    await db.insert(
      'user_2fa_settings',
      settings.toMap(),
    );
  }

  /// Mettre a jour les parametres 2FA
  Future<void> updateSettings(User2FASettings settings) async {
    final db = await _db.database;
    final updatedSettings = settings.copyWith(updatedAt: DateTime.now());

    await db.update(
      'user_2fa_settings',
      updatedSettings.toMap(),
      where: 'id = ?',
      whereArgs: [settings.id],
    );
  }

  /// Mettre a jour l'email
  Future<void> updateEmail(String userPhone, String email) async {
    final db = await _db.database;
    await db.update(
      'user_2fa_settings',
      {
        'email': email,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'user_phone = ?',
      whereArgs: [userPhone],
    );
  }

  /// Activer/desactiver une methode 2FA
  Future<void> toggleMethod(String userPhone, String method, bool enabled) async {
    final db = await _db.database;
    final column = '${method}_enabled';

    await db.update(
      'user_2fa_settings',
      {
        column: enabled ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'user_phone = ?',
      whereArgs: [userPhone],
    );
  }

  /// Mettre a jour le seuil de transaction
  Future<void> updateThreshold(String userPhone, int threshold) async {
    final db = await _db.database;
    await db.update(
      'user_2fa_settings',
      {
        'transaction_threshold': threshold,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'user_phone = ?',
      whereArgs: [userPhone],
    );
  }

  /// Supprimer les parametres d'un utilisateur
  Future<void> deleteSettings(String userPhone) async {
    final db = await _db.database;
    await db.delete(
      'user_2fa_settings',
      where: 'user_phone = ?',
      whereArgs: [userPhone],
    );
  }
}
