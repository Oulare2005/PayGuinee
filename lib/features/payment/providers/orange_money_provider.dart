import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../data/models/payment.dart';
import '../config/orange_money_config.dart';
import 'payment_provider_interface.dart';

/// Orange Money Guinea payment provider implementation
class OrangeMoneyProvider extends BasePaymentProvider {
  final http.Client _httpClient;
  String? _accessToken;
  DateTime? _tokenExpiry;

  // API credentials (should be loaded from secure storage in production)
  String? _clientId;
  String? _clientSecret;
  String? _merchantCode;

  OrangeMoneyProvider({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  /// Configure API credentials
  void configure({
    required String clientId,
    required String clientSecret,
    required String merchantCode,
  }) {
    _clientId = clientId;
    _clientSecret = clientSecret;
    _merchantCode = merchantCode;
  }

  @override
  PaymentProvider get providerType => PaymentProvider.orangeMoney;

  @override
  String get displayName => 'Orange Money';

  @override
  String get iconAsset => 'assets/icons/orange_money.png';

  @override
  int get minAmount => OrangeMoneyConfig.minTransactionAmount;

  @override
  int get maxAmount => OrangeMoneyConfig.maxTransactionAmount;

  @override
  Future<bool> isAvailable() async {
    // Check if configured
    if (_clientId == null || _clientSecret == null) {
      return true; // Allow USSD-only mode
    }

    try {
      await _ensureValidToken();
      return true;
    } catch (e) {
      return true; // Still available for USSD
    }
  }

  @override
  bool validatePhoneNumber(String phoneNumber) {
    return OrangeMoneyConfig.isValidOrangeNumber(phoneNumber);
  }

  @override
  String formatPhoneNumber(String phoneNumber) {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

    if (cleaned.startsWith('224')) {
      return cleaned;
    } else if (cleaned.startsWith('00224')) {
      return cleaned.substring(2);
    } else if (cleaned.length == 9 && cleaned.startsWith('6')) {
      return '224$cleaned';
    }

    return cleaned;
  }

  @override
  String generateUssdCode(PaymentRequest request) {
    final merchantCode = request.merchantCode ?? _merchantCode ?? '';
    // Format: *144*4*1*[code_marchand]*[montant]#
    return '${OrangeMoneyConfig.ussdMerchantPayment}$merchantCode*${request.amount}#';
  }

  @override
  Future<PaymentResult> initiatePayment(PaymentRequest request) async {
    // If push notification payment
    if (request.method == PaymentMethod.push && request.phoneNumber != null) {
      return await _initiateApiPayment(request);
    }

    // For QR or USSD, just return success to start the flow
    // The actual payment happens when user scans QR or dials USSD
    return PaymentResult.success(
      transactionId: request.saleId,
      metadata: {
        'ussd_code': generateUssdCode(request),
        'method': request.method.value,
      },
    );
  }

  Future<PaymentResult> _initiateApiPayment(PaymentRequest request) async {
    try {
      await _ensureValidToken();

      final response = await _httpClient.post(
        Uri.parse('${OrangeMoneyConfig.apiBaseUrl}/mp/pay'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'merchant_code': request.merchantCode ?? _merchantCode,
          'subscriber_msisdn': formatPhoneNumber(request.phoneNumber!),
          'amount': request.amount,
          'currency': OrangeMoneyConfig.currencyCode,
          'order_id': request.saleId,
          'description': request.description ?? 'Paiement PayGuinée',
        }),
      ).timeout(OrangeMoneyConfig.connectionTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return PaymentResult.success(
          transactionId: request.saleId,
          providerTxId: data['txn_id'] ?? data['transaction_id'],
          metadata: data,
        );
      } else {
        final error = _parseErrorResponse(response);
        return PaymentResult.failure(
          errorCode: error['code'] ?? 'API_ERROR',
          errorMessage: error['message'] ??
              OrangeMoneyConfig.getErrorMessage('UNKNOWN_ERROR'),
        );
      }
    } on TimeoutException {
      return PaymentResult.failure(
        errorCode: 'TIMEOUT',
        errorMessage: OrangeMoneyConfig.getErrorMessage('TIMEOUT'),
      );
    } catch (e) {
      return PaymentResult.failure(
        errorCode: 'NETWORK_ERROR',
        errorMessage: OrangeMoneyConfig.getErrorMessage('NETWORK_ERROR'),
      );
    }
  }

  @override
  Future<PaymentStatusResult> checkStatus(String transactionId) async {
    try {
      await _ensureValidToken();

      final response = await _httpClient.get(
        Uri.parse('${OrangeMoneyConfig.apiBaseUrl}/mp/pay/$transactionId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      ).timeout(OrangeMoneyConfig.statusCheckTimeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final apiStatus = data['status'] ?? 'PENDING';
        final internalStatus = OrangeMoneyConfig.mapStatus(apiStatus);

        return PaymentStatusResult(
          status: PaymentStatus.fromString(internalStatus),
          providerTxId: data['txn_id'] ?? transactionId,
          completedAt: internalStatus == 'completed' ? DateTime.now() : null,
        );
      } else {
        return PaymentStatusResult(
          status: PaymentStatus.pending,
        );
      }
    } catch (e) {
      // Return pending on error - will retry
      return PaymentStatusResult(
        status: PaymentStatus.pending,
      );
    }
  }

  @override
  String getErrorMessage(String errorCode) {
    return OrangeMoneyConfig.getErrorMessage(errorCode);
  }

  /// Ensure we have a valid OAuth token
  Future<void> _ensureValidToken() async {
    if (_clientId == null || _clientSecret == null) {
      throw Exception('Orange Money API credentials not configured');
    }

    if (_accessToken != null &&
        _tokenExpiry != null &&
        _tokenExpiry!.isAfter(DateTime.now())) {
      return;
    }

    final credentials = base64Encode(utf8.encode('$_clientId:$_clientSecret'));

    final response = await _httpClient.post(
      Uri.parse(OrangeMoneyConfig.authUrl),
      headers: {
        'Authorization': 'Basic $credentials',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: 'grant_type=client_credentials',
    ).timeout(OrangeMoneyConfig.connectionTimeout);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      _accessToken = data['access_token'];
      final expiresIn = data['expires_in'] as int? ?? 3600;
      _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
    } else {
      throw Exception('Failed to obtain Orange Money access token');
    }
  }

  Map<String, String> _parseErrorResponse(http.Response response) {
    try {
      final data = json.decode(response.body);
      final code = data['code'] ?? data['error_code'] ?? 'UNKNOWN_ERROR';
      return {
        'code': code,
        'message': OrangeMoneyConfig.getErrorMessage(code),
      };
    } catch (e) {
      return {
        'code': 'UNKNOWN_ERROR',
        'message': OrangeMoneyConfig.getErrorMessage('UNKNOWN_ERROR'),
      };
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
