import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../data/models/payment.dart';
import '../config/mtn_momo_config.dart';
import 'payment_provider_interface.dart';

/// MTN Mobile Money Guinea payment provider implementation
/// Uses GSMA MoMo API (Collection - Request to Pay)
class MtnMomoProvider extends BasePaymentProvider {
  final http.Client _httpClient;
  final Uuid _uuid = const Uuid();
  String? _accessToken;
  DateTime? _tokenExpiry;

  // API credentials (should be loaded from secure storage in production)
  String? _subscriptionKey;
  String? _apiUser;
  String? _apiKey;
  String? _targetEnvironment;
  String? _callbackUrl;

  MtnMomoProvider({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  /// Configure API credentials
  void configure({
    required String subscriptionKey,
    required String apiUser,
    required String apiKey,
    String targetEnvironment = 'mtngn',
    String? callbackUrl,
  }) {
    _subscriptionKey = subscriptionKey;
    _apiUser = apiUser;
    _apiKey = apiKey;
    _targetEnvironment = targetEnvironment;
    _callbackUrl = callbackUrl;
  }

  String get _baseUrl => _targetEnvironment == 'sandbox'
      ? MtnMomoConfig.sandboxUrl
      : MtnMomoConfig.apiBaseUrl;

  @override
  PaymentProvider get providerType => PaymentProvider.mtnMomo;

  @override
  String get displayName => 'MTN Mobile Money';

  @override
  String get iconAsset => 'assets/icons/mtn_momo.png';

  @override
  int get minAmount => MtnMomoConfig.minTransactionAmount;

  @override
  int get maxAmount => MtnMomoConfig.maxTransactionAmount;

  @override
  Future<bool> isAvailable() async {
    // Check if configured
    if (_subscriptionKey == null || _apiUser == null || _apiKey == null) {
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
    return MtnMomoConfig.isValidMtnNumber(phoneNumber);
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
    final merchantCode = request.merchantCode ?? '';
    // Format: *156*1*[code_marchand]*[montant]#
    return '${MtnMomoConfig.ussdMerchantPayment}$merchantCode*${request.amount}#';
  }

  @override
  Future<PaymentResult> initiatePayment(PaymentRequest request) async {
    // If push notification payment (Request to Pay)
    if (request.method == PaymentMethod.push && request.phoneNumber != null) {
      return await _initiateRequestToPay(request);
    }

    // For QR or USSD, just return success to start the flow
    return PaymentResult.success(
      transactionId: request.saleId,
      metadata: {
        'ussd_code': generateUssdCode(request),
        'method': request.method.value,
      },
    );
  }

  /// Initiate a Request to Pay (Push notification to payer)
  Future<PaymentResult> _initiateRequestToPay(PaymentRequest request) async {
    try {
      await _ensureValidToken();

      final referenceId = _uuid.v4();
      final formattedPhone = formatPhoneNumber(request.phoneNumber!);

      final requestBody = {
        'amount': request.amount.toString(),
        'currency': MtnMomoConfig.currencyCode,
        'externalId': request.saleId,
        'payer': {
          'partyIdType': 'MSISDN',
          'partyId': formattedPhone,
        },
        'payerMessage': request.description ?? 'Paiement PayGuinée',
        'payeeNote': 'Paiement marchand',
      };

      final headers = {
        'Authorization': 'Bearer $_accessToken',
        'X-Reference-Id': referenceId,
        'X-Target-Environment': _targetEnvironment ?? 'mtngn',
        'Ocp-Apim-Subscription-Key': _subscriptionKey!,
        'Content-Type': 'application/json',
      };

      if (_callbackUrl != null) {
        headers['X-Callback-Url'] = _callbackUrl!;
      }

      final response = await _httpClient.post(
        Uri.parse('$_baseUrl${MtnMomoConfig.collectionPath}/requesttopay'),
        headers: headers,
        body: json.encode(requestBody),
      ).timeout(MtnMomoConfig.connectionTimeout);

      if (response.statusCode == 202) {
        // Request accepted, payment is pending user approval
        return PaymentResult.success(
          transactionId: request.saleId,
          providerTxId: referenceId,
          metadata: {
            'reference_id': referenceId,
            'external_id': request.saleId,
          },
        );
      } else {
        final error = _parseErrorResponse(response);
        return PaymentResult.failure(
          errorCode: error['code'] ?? 'API_ERROR',
          errorMessage: error['message'] ??
              MtnMomoConfig.getErrorMessage('UNKNOWN_ERROR'),
        );
      }
    } on TimeoutException {
      return PaymentResult.failure(
        errorCode: 'TIMEOUT',
        errorMessage: MtnMomoConfig.getErrorMessage('TIMEOUT'),
      );
    } catch (e) {
      return PaymentResult.failure(
        errorCode: 'NETWORK_ERROR',
        errorMessage: MtnMomoConfig.getErrorMessage('NETWORK_ERROR'),
      );
    }
  }

  @override
  Future<PaymentStatusResult> checkStatus(String transactionId) async {
    try {
      await _ensureValidToken();

      final response = await _httpClient.get(
        Uri.parse(
            '$_baseUrl${MtnMomoConfig.collectionPath}/requesttopay/$transactionId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'X-Target-Environment': _targetEnvironment ?? 'mtngn',
          'Ocp-Apim-Subscription-Key': _subscriptionKey!,
        },
      ).timeout(MtnMomoConfig.statusCheckTimeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final apiStatus = data['status'] ?? 'PENDING';
        final internalStatus = MtnMomoConfig.mapStatus(apiStatus);

        String? errorCode;
        String? errorMessage;

        if (data['reason'] != null) {
          final reason = data['reason'];
          errorCode = reason['code'];
          errorMessage = MtnMomoConfig.getErrorMessage(errorCode ?? '');
        }

        return PaymentStatusResult(
          status: PaymentStatus.fromString(internalStatus),
          providerTxId: transactionId,
          errorCode: errorCode,
          errorMessage: errorMessage,
          completedAt: internalStatus == 'completed' ? DateTime.now() : null,
        );
      } else if (response.statusCode == 404) {
        return PaymentStatusResult(
          status: PaymentStatus.failed,
          errorCode: 'RESOURCE_NOT_FOUND',
          errorMessage: MtnMomoConfig.getErrorMessage('RESOURCE_NOT_FOUND'),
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
    return MtnMomoConfig.getErrorMessage(errorCode);
  }

  /// Ensure we have a valid OAuth token
  Future<void> _ensureValidToken() async {
    if (_subscriptionKey == null || _apiUser == null || _apiKey == null) {
      throw Exception('MTN MoMo API credentials not configured');
    }

    if (_accessToken != null &&
        _tokenExpiry != null &&
        _tokenExpiry!.isAfter(DateTime.now())) {
      return;
    }

    final credentials = base64Encode(utf8.encode('$_apiUser:$_apiKey'));

    final response = await _httpClient.post(
      Uri.parse('$_baseUrl${MtnMomoConfig.collectionPath}/token/'),
      headers: {
        'Authorization': 'Basic $credentials',
        'Ocp-Apim-Subscription-Key': _subscriptionKey!,
      },
    ).timeout(MtnMomoConfig.connectionTimeout);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      _accessToken = data['access_token'];
      final expiresIn = data['expires_in'] as int? ?? 3600;
      _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
    } else {
      throw Exception('Failed to obtain MTN MoMo access token');
    }
  }

  Map<String, String> _parseErrorResponse(http.Response response) {
    try {
      final data = json.decode(response.body);
      final code = data['code'] ?? data['error'] ?? 'UNKNOWN_ERROR';
      return {
        'code': code,
        'message': MtnMomoConfig.getErrorMessage(code),
      };
    } catch (e) {
      return {
        'code': 'UNKNOWN_ERROR',
        'message': MtnMomoConfig.getErrorMessage('UNKNOWN_ERROR'),
      };
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
