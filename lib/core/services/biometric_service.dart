import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service d'authentification biometrique
class BiometricService {
  static final BiometricService _instance = BiometricService._internal();
  factory BiometricService() => _instance;
  BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();

  /// Verifier si le biometrique est disponible
  Future<bool> isAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (e) {
      return false;
    }
  }

  /// Obtenir les types de biometrique disponibles
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  /// Authentifier l'utilisateur
  Future<bool> authenticate({String reason = 'Veuillez vous authentifier'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (e) {
      return false;
    }
  }

  /// Verifier si le biometrique est active
  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('biometric_enabled') ?? false;
  }

  /// Activer/desactiver le biometrique
  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', enabled);
  }

  /// Authentifier si le biometrique est active
  Future<bool> authenticateIfEnabled() async {
    final isEnabled = await isBiometricEnabled();
    if (!isEnabled) return true;

    final isAvail = await isAvailable();
    if (!isAvail) return true;

    return authenticate();
  }

  /// Authentifier pour une transaction
  Future<bool> authenticateForTransaction(int amount) async {
    final isAvail = await isAvailable();
    if (!isAvail) return false;

    final formattedAmount = amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );

    return authenticate(
      reason: 'Confirmez la transaction de $formattedAmount GNF',
    );
  }

  /// Verifier si Face ID est disponible
  Future<bool> hasFaceId() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.face);
    } catch (e) {
      return false;
    }
  }

  /// Verifier si l'empreinte digitale est disponible
  Future<bool> hasFingerprint() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.fingerprint);
    } catch (e) {
      return false;
    }
  }

  /// Obtenir le nom du type de biometrie principal disponible
  Future<String> getBiometricTypeName() async {
    if (await hasFaceId()) {
      return 'Face ID';
    } else if (await hasFingerprint()) {
      return 'Empreinte digitale';
    }
    return 'Biometrique';
  }
}
