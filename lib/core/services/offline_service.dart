import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Service de gestion du mode hors-ligne
class OfflineService {
  static final OfflineService _instance = OfflineService._internal();
  factory OfflineService() => _instance;
  OfflineService._internal();

  static const String _pendingTransactionsKey = 'pending_transactions';
  static const String _cachedDataKey = 'cached_data';

  /// Verifier la connectivite
  Future<bool> isOnline() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  /// Ecouter les changements de connectivite
  Stream<ConnectivityResult> get connectivityStream {
    return Connectivity().onConnectivityChanged;
  }

  /// Sauvegarder une transaction en attente
  Future<void> savePendingTransaction(Map<String, dynamic> transaction) async {
    final prefs = await SharedPreferences.getInstance();
    final pending = await getPendingTransactions();

    transaction['savedAt'] = DateTime.now().toIso8601String();
    transaction['id'] = DateTime.now().millisecondsSinceEpoch.toString();
    pending.add(transaction);

    await prefs.setString(_pendingTransactionsKey, json.encode(pending));
  }

  /// Recuperer les transactions en attente
  Future<List<Map<String, dynamic>>> getPendingTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_pendingTransactionsKey);

    if (data == null) return [];

    final list = json.decode(data) as List;
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Supprimer une transaction en attente
  Future<void> removePendingTransaction(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final pending = await getPendingTransactions();

    pending.removeWhere((t) => t['id'] == id);

    await prefs.setString(_pendingTransactionsKey, json.encode(pending));
  }

  /// Vider les transactions en attente
  Future<void> clearPendingTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingTransactionsKey);
  }

  /// Mettre en cache des donnees
  Future<void> cacheData(String key, dynamic data) async {
    final prefs = await SharedPreferences.getInstance();
    final cache = await _getCache();

    cache[key] = {
      'data': data,
      'cachedAt': DateTime.now().toIso8601String(),
    };

    await prefs.setString(_cachedDataKey, json.encode(cache));
  }

  /// Recuperer des donnees du cache
  Future<T?> getCachedData<T>(String key, {Duration? maxAge}) async {
    final cache = await _getCache();
    final entry = cache[key];

    if (entry == null) return null;

    if (maxAge != null) {
      final cachedAt = DateTime.parse(entry['cachedAt']);
      if (DateTime.now().difference(cachedAt) > maxAge) {
        return null; // Cache expire
      }
    }

    return entry['data'] as T?;
  }

  Future<Map<String, dynamic>> _getCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_cachedDataKey);

    if (data == null) return {};

    return Map<String, dynamic>.from(json.decode(data));
  }

  /// Vider le cache
  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedDataKey);
  }

  /// Synchroniser les transactions en attente
  Future<SyncResult> syncPendingTransactions(
    Future<bool> Function(Map<String, dynamic>) syncFunction,
  ) async {
    if (!await isOnline()) {
      return SyncResult(success: false, message: 'Pas de connexion internet');
    }

    final pending = await getPendingTransactions();
    int synced = 0;
    int failed = 0;
    List<String> errors = [];

    for (final transaction in pending) {
      try {
        final success = await syncFunction(transaction);
        if (success) {
          await removePendingTransaction(transaction['id']);
          synced++;
        } else {
          failed++;
        }
      } catch (e) {
        failed++;
        errors.add(e.toString());
      }
    }

    return SyncResult(
      success: failed == 0,
      synced: synced,
      failed: failed,
      message: 'Synchronise: $synced, Echoue: $failed',
      errors: errors,
    );
  }
}

class SyncResult {
  final bool success;
  final int synced;
  final int failed;
  final String message;
  final List<String> errors;

  SyncResult({
    required this.success,
    this.synced = 0,
    this.failed = 0,
    required this.message,
    this.errors = const [],
  });
}
