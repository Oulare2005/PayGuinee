import 'dart:async';
import '../db/app_database.dart';
import '../models/payment.dart';
import '../models/sale.dart';
import '../services/api_client.dart';
import 'payment_repository.dart';
import 'sale_repository.dart';

/// Repository for handling data synchronization between local DB and backend
class SyncRepository {
  final AppDatabase _db;
  final ApiClient _apiClient;
  final PaymentRepository _paymentRepository;
  final SaleRepository _saleRepository;

  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  SyncRepository({
    AppDatabase? db,
    required ApiClient apiClient,
    PaymentRepository? paymentRepository,
    SaleRepository? saleRepository,
  })  : _db = db ?? AppDatabase.instance,
        _apiClient = apiClient,
        _paymentRepository = paymentRepository ?? PaymentRepository(),
        _saleRepository = saleRepository ?? SaleRepository();

  /// Check if sync is in progress
  bool get isSyncing => _isSyncing;

  /// Get last sync time
  DateTime? get lastSyncTime => _lastSyncTime;

  /// Sync all unsynced data
  Future<SyncSummary> syncAll() async {
    if (_isSyncing) {
      return SyncSummary(
        salesResult: null,
        paymentsResult: null,
        error: 'Synchronisation déjà en cours',
      );
    }

    _isSyncing = true;

    try {
      // Sync sales first
      final salesResult = await _syncSales();

      // Then sync payments
      final paymentsResult = await _syncPayments();

      _lastSyncTime = DateTime.now();

      return SyncSummary(
        salesResult: salesResult,
        paymentsResult: paymentsResult,
      );
    } catch (e) {
      return SyncSummary(
        salesResult: null,
        paymentsResult: null,
        error: e.toString(),
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync unsynced sales
  Future<SyncResult?> _syncSales() async {
    final unsyncedSales = await _saleRepository.getUnsynced();

    if (unsyncedSales.isEmpty) {
      return null;
    }

    try {
      final result = await _apiClient.syncSales(unsyncedSales);

      // Mark synced sales
      if (result.syncedIds.isNotEmpty) {
        await _saleRepository.markMultipleSynced(result.syncedIds);
      }

      return result;
    } catch (e) {
      // Return partial result with error
      return SyncResult(
        syncedCount: 0,
        failedCount: unsyncedSales.length,
        syncedIds: [],
        failedIds: unsyncedSales.map((s) => s.id).toList(),
      );
    }
  }

  /// Sync unsynced payments
  Future<SyncResult?> _syncPayments() async {
    final unsyncedPayments = await _paymentRepository.getUnsynced();

    if (unsyncedPayments.isEmpty) {
      return null;
    }

    try {
      final result = await _apiClient.syncPayments(unsyncedPayments);

      // Mark synced payments
      if (result.syncedIds.isNotEmpty) {
        await _paymentRepository.markMultipleSynced(result.syncedIds);
      }

      return result;
    } catch (e) {
      // Return partial result with error
      return SyncResult(
        syncedCount: 0,
        failedCount: unsyncedPayments.length,
        syncedIds: [],
        failedIds: unsyncedPayments.map((p) => p.id).toList(),
      );
    }
  }

  /// Sync a specific payment
  Future<bool> syncPayment(String paymentId) async {
    final payment = await _paymentRepository.getById(paymentId);
    if (payment == null || payment.synced) {
      return true;
    }

    try {
      final result = await _apiClient.syncPayments([payment]);
      if (result.syncedIds.contains(paymentId)) {
        await _paymentRepository.markSynced(paymentId);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Sync a specific sale
  Future<bool> syncSale(String saleId) async {
    final sale = await _saleRepository.getById(saleId);
    if (sale == null || sale.synced) {
      return true;
    }

    try {
      final result = await _apiClient.syncSales([sale]);
      if (result.syncedIds.contains(saleId)) {
        await _saleRepository.markSynced(saleId);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get count of unsynced items
  Future<UnsyncedCount> getUnsyncedCount() async {
    final unsyncedSales = await _saleRepository.getUnsynced();
    final unsyncedPayments = await _paymentRepository.getUnsynced();

    return UnsyncedCount(
      sales: unsyncedSales.length,
      payments: unsyncedPayments.length,
    );
  }

  /// Check if there are unsynced items
  Future<bool> hasUnsyncedData() async {
    final count = await getUnsyncedCount();
    return count.total > 0;
  }

  /// Start periodic sync
  Timer startPeriodicSync({
    Duration interval = const Duration(minutes: 5),
    void Function(SyncSummary)? onSyncComplete,
  }) {
    return Timer.periodic(interval, (_) async {
      final result = await syncAll();
      onSyncComplete?.call(result);
    });
  }
}

/// Summary of sync operation
class SyncSummary {
  final SyncResult? salesResult;
  final SyncResult? paymentsResult;
  final String? error;

  SyncSummary({
    this.salesResult,
    this.paymentsResult,
    this.error,
  });

  bool get hasError => error != null;

  bool get isSuccess =>
      !hasError &&
      (salesResult?.isSuccess ?? true) &&
      (paymentsResult?.isSuccess ?? true);

  int get totalSynced =>
      (salesResult?.syncedCount ?? 0) + (paymentsResult?.syncedCount ?? 0);

  int get totalFailed =>
      (salesResult?.failedCount ?? 0) + (paymentsResult?.failedCount ?? 0);

  String get summary {
    if (hasError) {
      return 'Erreur de synchronisation: $error';
    }

    final parts = <String>[];

    if (salesResult != null) {
      parts.add('${salesResult!.syncedCount} vente(s)');
    }
    if (paymentsResult != null) {
      parts.add('${paymentsResult!.syncedCount} paiement(s)');
    }

    if (parts.isEmpty) {
      return 'Aucune donnée à synchroniser';
    }

    return 'Synchronisé: ${parts.join(', ')}';
  }
}

/// Count of unsynced items
class UnsyncedCount {
  final int sales;
  final int payments;

  UnsyncedCount({
    required this.sales,
    required this.payments,
  });

  int get total => sales + payments;
}
