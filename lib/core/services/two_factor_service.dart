import 'dart:math';
import '../../data/models/two_factor_code.dart';
import '../../data/models/user_2fa_settings.dart';
import '../../data/repositories/two_factor_repository.dart';
import 'biometric_service.dart';

/// Resultat de la verification 2FA
class TwoFactorResult {
  final bool success;
  final String? error;
  final TwoFactorCode? code;

  TwoFactorResult({
    required this.success,
    this.error,
    this.code,
  });

  factory TwoFactorResult.success([TwoFactorCode? code]) =>
      TwoFactorResult(success: true, code: code);

  factory TwoFactorResult.failure(String error) =>
      TwoFactorResult(success: false, error: error);
}

/// Service de gestion de l'authentification a deux facteurs
class TwoFactorService {
  static final TwoFactorService _instance = TwoFactorService._internal();
  factory TwoFactorService() => _instance;
  TwoFactorService._internal();

  final TwoFactorRepository _repository = TwoFactorRepository();
  final BiometricService _biometricService = BiometricService();

  // ========== Generation de codes ==========

  /// Generer un code a 6 chiffres
  String generateCode() {
    final random = Random.secure();
    return List.generate(6, (_) => random.nextInt(10)).join();
  }

  // ========== Envoi de codes ==========

  /// Envoyer un code SMS
  Future<TwoFactorResult> sendSmsCode({
    required String phone,
    required TwoFactorPurpose purpose,
    String? transactionId,
  }) async {
    try {
      // Invalider les codes precedents
      await _repository.invalidatePreviousCodes(phone, TwoFactorType.sms, purpose);

      // Generer un nouveau code
      final code = generateCode();

      // Sauvegarder le code
      final twoFactorCode = await _repository.createCode(
        userPhone: phone,
        code: code,
        type: TwoFactorType.sms,
        purpose: purpose,
        transactionId: transactionId,
      );

      // TODO: Integrer avec un service SMS reel (Twilio, MessageBird, etc.)
      // Pour l'instant, on simule l'envoi
      print('SMS Code envoye a $phone: $code');

      // En mode debug, on peut afficher le code
      // Dans une vraie app, ce serait envoye via API SMS

      return TwoFactorResult.success(twoFactorCode);
    } catch (e) {
      return TwoFactorResult.failure('Erreur envoi SMS: $e');
    }
  }

  /// Envoyer un code Email
  Future<TwoFactorResult> sendEmailCode({
    required String email,
    required String phone,
    required TwoFactorPurpose purpose,
    String? transactionId,
  }) async {
    try {
      // Invalider les codes precedents
      await _repository.invalidatePreviousCodes(phone, TwoFactorType.email, purpose);

      // Generer un nouveau code
      final code = generateCode();

      // Sauvegarder le code
      final twoFactorCode = await _repository.createCode(
        userPhone: phone,
        code: code,
        type: TwoFactorType.email,
        purpose: purpose,
        transactionId: transactionId,
      );

      // TODO: Integrer avec un service Email reel (SendGrid, Mailgun, etc.)
      // Pour l'instant, on simule l'envoi
      print('Email Code envoye a $email: $code');

      return TwoFactorResult.success(twoFactorCode);
    } catch (e) {
      return TwoFactorResult.failure('Erreur envoi Email: $e');
    }
  }

  // ========== Verification de codes ==========

  /// Verifier un code SMS ou Email
  Future<TwoFactorResult> verifyCode({
    required String phone,
    required String inputCode,
    required TwoFactorType type,
    required TwoFactorPurpose purpose,
  }) async {
    try {
      // Obtenir le code valide
      final storedCode = await _repository.getValidCode(phone, type, purpose);

      if (storedCode == null) {
        return TwoFactorResult.failure('Code expire ou inexistant');
      }

      if (storedCode.isExpired) {
        return TwoFactorResult.failure('Code expire');
      }

      if (storedCode.isBlocked) {
        return TwoFactorResult.failure('Trop de tentatives. Veuillez demander un nouveau code.');
      }

      // Verifier le code
      if (storedCode.code != inputCode) {
        await _repository.incrementAttempts(storedCode.id);
        final remaining = TwoFactorCode.maxAttempts - storedCode.attempts - 1;
        return TwoFactorResult.failure(
          'Code invalide. $remaining tentative(s) restante(s).'
        );
      }

      // Marquer comme verifie
      await _repository.markVerified(storedCode.id);

      return TwoFactorResult.success(storedCode);
    } catch (e) {
      return TwoFactorResult.failure('Erreur de verification: $e');
    }
  }

  // ========== Verification biometrique ==========

  /// Verifier avec biometrie
  Future<TwoFactorResult> verifyBiometric({String? reason}) async {
    try {
      final isAvailable = await _biometricService.isAvailable();
      if (!isAvailable) {
        return TwoFactorResult.failure('Biometrie non disponible');
      }

      final authenticated = await _biometricService.authenticate(
        reason: reason ?? 'Veuillez vous authentifier',
      );

      if (authenticated) {
        return TwoFactorResult.success();
      } else {
        return TwoFactorResult.failure('Authentification biometrique echouee');
      }
    } catch (e) {
      return TwoFactorResult.failure('Erreur biometrique: $e');
    }
  }

  /// Authentifier pour une transaction
  Future<TwoFactorResult> authenticateForTransaction({
    required int amount,
    required String userPhone,
  }) async {
    final settings = await getSettings(userPhone);

    // Verifier si le montant depasse le seuil
    if (amount < settings.transactionThreshold) {
      return TwoFactorResult.success();
    }

    // Verifier avec biometrie si active
    if (settings.biometricEnabled) {
      return await verifyBiometric(
        reason: 'Verifiez votre identite pour cette transaction de ${_formatAmount(amount)} GNF',
      );
    }

    // Sinon, il faudra passer par la page de verification complete
    return TwoFactorResult.failure('Verification 2FA requise');
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  // ========== Gestion des parametres ==========

  /// Obtenir les parametres 2FA d'un utilisateur
  Future<User2FASettings> getSettings(String phone) async {
    return await _repository.getOrCreateSettings(phone);
  }

  /// Mettre a jour les parametres
  Future<void> updateSettings(User2FASettings settings) async {
    await _repository.updateSettings(settings);
  }

  /// Activer/desactiver SMS
  Future<void> setSmsEnabled(String phone, bool enabled) async {
    await _repository.toggleMethod(phone, 'sms', enabled);
  }

  /// Activer/desactiver Email
  Future<void> setEmailEnabled(String phone, bool enabled) async {
    await _repository.toggleMethod(phone, 'email', enabled);
  }

  /// Activer/desactiver Biometrie
  Future<void> setBiometricEnabled(String phone, bool enabled) async {
    await _repository.toggleMethod(phone, 'biometric', enabled);
  }

  /// Mettre a jour l'email
  Future<void> updateEmail(String phone, String email) async {
    await _repository.updateEmail(phone, email);
  }

  /// Mettre a jour le seuil de transaction
  Future<void> updateThreshold(String phone, int threshold) async {
    await _repository.updateThreshold(phone, threshold);
  }

  // ========== Verification requise ==========

  /// Verifier si la verification 2FA est requise pour une transaction
  Future<bool> requiresVerification(String phone, int amount) async {
    final settings = await getSettings(phone);
    return amount >= settings.transactionThreshold;
  }

  /// Verifier si au moins une methode 2FA est activee
  Future<bool> hasAny2FAEnabled(String phone) async {
    final settings = await getSettings(phone);
    return settings.hasAnyMethodEnabled;
  }

  // ========== Nettoyage ==========

  /// Nettoyer les codes expires
  Future<void> cleanupExpiredCodes() async {
    await _repository.cleanExpiredCodes();
  }
}
