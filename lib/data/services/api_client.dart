import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/payment.dart';
import '../models/sale.dart';
import '../../core/errors/payment_errors.dart';

/// API client for backend communication
class ApiClient {
  final http.Client _httpClient;
  final String baseUrl;
  String? _authToken;

  static const Duration _timeout = Duration(seconds: 30);

  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Set authentication token
  void setAuthToken(String token) {
    _authToken = token;
  }

  /// Clear authentication token
  void clearAuthToken() {
    _authToken = null;
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  // ==========================================================================
  // PAYMENTS ENDPOINTS
  // ==========================================================================

  /// Create a new payment
  /// POST /api/payments
  Future<Payment> createPayment(Payment payment) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/payments'),
            headers: _headers,
            body: json.encode(payment.toMap()),
          )
          .timeout(_timeout);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        return Payment.fromMap(data);
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la création du paiement',
        originalError: e,
      );
    }
  }

  /// Get payment by ID
  /// GET /api/payments/{id}
  Future<Payment?> getPayment(String id) async {
    try {
      final response = await _httpClient
          .get(
            Uri.parse('$baseUrl/api/payments/$id'),
            headers: _headers,
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Payment.fromMap(data);
      }

      if (response.statusCode == 404) {
        return null;
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la récupération du paiement',
        originalError: e,
      );
    }
  }

  /// Get payment status
  /// GET /api/payments/{id}/status
  Future<PaymentStatusResult> getPaymentStatus(String id) async {
    try {
      final response = await _httpClient
          .get(
            Uri.parse('$baseUrl/api/payments/$id/status'),
            headers: _headers,
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return PaymentStatusResult(
          status: PaymentStatus.fromString(data['status'] as String? ?? 'pending'),
          providerTxId: data['provider_tx_id'] as String?,
          errorCode: data['error_code'] as String?,
          errorMessage: data['error_message'] as String?,
          completedAt: data['completed_at'] != null
              ? DateTime.parse(data['completed_at'] as String)
              : null,
        );
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la vérification du statut',
        originalError: e,
      );
    }
  }

  /// Sync payments batch
  /// POST /api/payments/sync
  Future<SyncResult> syncPayments(List<Payment> payments) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/payments/sync'),
            headers: _headers,
            body: json.encode({
              'payments': payments.map((p) => p.toMap()).toList(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return SyncResult(
          syncedCount: data['synced_count'] as int? ?? 0,
          failedCount: data['failed_count'] as int? ?? 0,
          syncedIds: (data['synced_ids'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          failedIds: (data['failed_ids'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
        );
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la synchronisation des paiements',
        originalError: e,
      );
    }
  }

  // ==========================================================================
  // SALES ENDPOINTS
  // ==========================================================================

  /// Create a new sale
  /// POST /api/sales
  Future<Sale> createSale(Sale sale) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/sales'),
            headers: _headers,
            body: json.encode(sale.toMap()),
          )
          .timeout(_timeout);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        return Sale.fromMap(data);
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la création de la vente',
        originalError: e,
      );
    }
  }

  /// Sync sales batch
  /// POST /api/sales/sync
  Future<SyncResult> syncSales(List<Sale> sales) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/sales/sync'),
            headers: _headers,
            body: json.encode({
              'sales': sales.map((s) => s.toMap()).toList(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return SyncResult(
          syncedCount: data['synced_count'] as int? ?? 0,
          failedCount: data['failed_count'] as int? ?? 0,
          syncedIds: (data['synced_ids'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          failedIds: (data['failed_ids'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
        );
      }

      throw _handleError(response);
    } on TimeoutException {
      throw NetworkPaymentException.timeout();
    } catch (e) {
      if (e is PaymentException) rethrow;
      throw NetworkPaymentException(
        message: 'Erreur lors de la synchronisation des ventes',
        originalError: e,
      );
    }
  }

  // ==========================================================================
  // ERROR HANDLING
  // ==========================================================================

  PaymentException _handleError(http.Response response) {
    try {
      final data = json.decode(response.body);
      final code = data['code'] ?? data['error'] ?? 'UNKNOWN_ERROR';
      final message = data['message'] ?? data['error_description'];
      return parsePaymentError(code, message: message);
    } catch (e) {
      if (response.statusCode >= 500) {
        return NetworkPaymentException.serverError(response.statusCode);
      }
      return PaymentException(
        code: 'HTTP_${response.statusCode}',
        message: 'Erreur HTTP ${response.statusCode}',
      );
    }
  }

  void dispose() {
    _httpClient.close();
  }
}

/// Result of sync operation
class SyncResult {
  final int syncedCount;
  final int failedCount;
  final List<String> syncedIds;
  final List<String> failedIds;

  SyncResult({
    required this.syncedCount,
    required this.failedCount,
    required this.syncedIds,
    required this.failedIds,
  });

  bool get hasFailures => failedCount > 0;
  bool get isSuccess => failedCount == 0 && syncedCount > 0;
}
