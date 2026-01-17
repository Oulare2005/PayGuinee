import 'dart:io';
import 'package:flutter/services.dart';
import '../../data/models/payment.dart';

/// USSD launcher for Android and iOS
/// Uses native MethodChannel to launch USSD codes
///
/// Differences between platforms:
/// - Android: Can launch USSD directly with CALL_PHONE permission
/// - iOS: Can only open Phone app, user must tap "Call"
class UssdLauncher {
  static const MethodChannel _channel = MethodChannel('com.payguinee/ussd');

  /// Check if USSD is supported on this device
  static Future<bool> isSupported() async {
    if (!Platform.isAndroid && !Platform.isIOS) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isSupported');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Check if CALL_PHONE permission is granted
  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Request CALL_PHONE permission
  static Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>('requestPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Launch USSD code
  /// Returns UssdResult with success status and method used
  ///
  /// On Android: Launches USSD directly or opens dialer
  /// On iOS: Opens Phone app, user must tap "Call"
  static Future<UssdResult> launchUssd(String ussdCode) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return UssdResult.failure('USSD non supporté sur cette plateforme');
    }

    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'launchUssd',
        {'ussdCode': ussdCode},
      );

      if (result != null) {
        final requiresUserAction = result['requiresUserAction'] as bool? ?? Platform.isIOS;

        return UssdResult(
          success: result['success'] as bool? ?? false,
          method: result['method'] as String? ?? 'unknown',
          ussdCode: ussdCode,
          message: result['message'] as String?,
          requiresUserAction: requiresUserAction,
        );
      }

      return UssdResult.failure('Résultat inattendu');
    } on PlatformException catch (e) {
      return UssdResult.failure(e.message ?? 'Erreur lors du lancement USSD');
    }
  }

  /// Launch USSD code on a specific SIM slot
  /// Note: SIM selection not supported on iOS
  static Future<UssdResult> launchUssdOnSim(String ussdCode, int slotIndex) async {
    // iOS doesn't support SIM selection, fall back to regular launch
    if (Platform.isIOS) {
      return launchUssd(ussdCode);
    }

    if (!Platform.isAndroid) {
      return UssdResult.failure('USSD non supporté sur cette plateforme');
    }

    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'launchUssdOnSim',
        {
          'ussdCode': ussdCode,
          'slotIndex': slotIndex,
        },
      );

      if (result != null) {
        return UssdResult(
          success: result['success'] as bool? ?? false,
          method: result['method'] as String? ?? 'unknown',
          ussdCode: ussdCode,
          message: result['message'] as String?,
        );
      }

      return UssdResult.failure('Résultat inattendu');
    } on PlatformException catch (e) {
      return UssdResult.failure(e.message ?? 'Erreur lors du lancement USSD');
    }
  }

  /// Get available SIM cards
  /// Note: Returns empty list on iOS (not supported)
  static Future<List<SimInfo>> getSimCards() async {
    // iOS doesn't allow reading SIM info
    if (Platform.isIOS) return [];

    if (!Platform.isAndroid) return [];

    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getSimCards');

      if (result != null) {
        return result
            .cast<Map<dynamic, dynamic>>()
            .map((sim) => SimInfo.fromMap(sim))
            .toList();
      }

      return [];
    } on PlatformException {
      return [];
    }
  }

  /// Get platform limitations for USSD
  static Future<Map<String, dynamic>> getPlatformLimitations() async {
    if (Platform.isIOS) {
      try {
        final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'getPlatformLimitations',
        );
        if (result != null) {
          return Map<String, dynamic>.from(result);
        }
      } on PlatformException {
        // Fall through to default
      }

      return {
        'canLaunchUssdDirectly': false,
        'canSelectSim': false,
        'canReadSimInfo': false,
        'ussdRequiresUserAction': true,
        'description':
            "iOS ne permet pas de lancer automatiquement les codes USSD. L'utilisateur devra appuyer sur 'Appeler' dans l'app Téléphone.",
      };
    }

    // Android defaults
    return {
      'canLaunchUssdDirectly': true,
      'canSelectSim': true,
      'canReadSimInfo': true,
      'ussdRequiresUserAction': false,
      'description': 'Android supporte le lancement USSD direct.',
    };
  }

  /// Check if platform is iOS (for UI adjustments)
  static bool get isIOS => Platform.isIOS;

  /// Check if platform is Android
  static bool get isAndroid => Platform.isAndroid;

  /// Get SIM card for a specific provider
  static Future<SimInfo?> getSimForProvider(PaymentProvider provider) async {
    final sims = await getSimCards();

    for (final sim in sims) {
      if (provider == PaymentProvider.orangeMoney && sim.isOrange) {
        return sim;
      }
      if (provider == PaymentProvider.mtnMomo && sim.isMtn) {
        return sim;
      }
    }

    return null;
  }

  /// Launch USSD code for the appropriate provider SIM
  static Future<UssdResult> launchUssdForProvider(
    String ussdCode,
    PaymentProvider provider,
  ) async {
    final sim = await getSimForProvider(provider);

    if (sim != null) {
      return launchUssdOnSim(ussdCode, sim.slotIndex);
    }

    // No specific SIM found, use default
    return launchUssd(ussdCode);
  }
}

/// Result of USSD launch operation
class UssdResult {
  final bool success;
  final String method; // 'direct', 'dial', 'tel_url'
  final String? ussdCode;
  final String? message;
  final String? error;
  final bool requiresUserAction; // true on iOS and dial fallback

  UssdResult({
    required this.success,
    required this.method,
    this.ussdCode,
    this.message,
    this.error,
    this.requiresUserAction = false,
  });

  factory UssdResult.failure(String error) {
    return UssdResult(
      success: false,
      method: 'none',
      error: error,
    );
  }

  /// Whether the USSD was launched directly (Android with permission)
  bool get isDirect => method == 'direct';

  /// Whether the dialer was opened (Android fallback)
  bool get isDial => method == 'dial';

  /// Whether Phone app was opened (iOS)
  bool get isTelUrl => method == 'tel_url';

  /// User-friendly message about what happened
  String get userMessage {
    if (!success) {
      return error ?? 'Erreur inconnue';
    }

    if (requiresUserAction) {
      if (isTelUrl) {
        return "L'app Téléphone s'est ouverte. Appuyez sur 'Appeler' pour exécuter le paiement.";
      }
      return "Le composeur s'est ouvert. Appuyez sur 'Appeler' pour exécuter le paiement.";
    }

    return message ?? 'Code USSD lancé avec succès';
  }
}

/// SIM card information
class SimInfo {
  final int slotIndex;
  final int? subscriptionId;
  final String? displayName;
  final String? carrierName;
  final String? number;
  final String? mcc;
  final String? mnc;
  final String? countryIso;
  final bool isGuinea;
  final bool isOrange;
  final bool isMtn;

  SimInfo({
    required this.slotIndex,
    this.subscriptionId,
    this.displayName,
    this.carrierName,
    this.number,
    this.mcc,
    this.mnc,
    this.countryIso,
    this.isGuinea = false,
    this.isOrange = false,
    this.isMtn = false,
  });

  factory SimInfo.fromMap(Map<dynamic, dynamic> map) {
    return SimInfo(
      slotIndex: map['slotIndex'] as int? ?? 0,
      subscriptionId: map['subscriptionId'] as int?,
      displayName: map['displayName'] as String?,
      carrierName: map['carrierName'] as String?,
      number: map['number'] as String?,
      mcc: map['mcc'] as String?,
      mnc: map['mnc'] as String?,
      countryIso: map['countryIso'] as String?,
      isGuinea: map['isGuinea'] as bool? ?? false,
      isOrange: map['isOrange'] as bool? ?? false,
      isMtn: map['isMtn'] as bool? ?? false,
    );
  }

  /// Get provider type based on SIM info
  PaymentProvider? get provider {
    if (isOrange) return PaymentProvider.orangeMoney;
    if (isMtn) return PaymentProvider.mtnMomo;
    return null;
  }

  @override
  String toString() {
    return 'SimInfo(slot: $slotIndex, carrier: $carrierName, isOrange: $isOrange, isMtn: $isMtn)';
  }
}
