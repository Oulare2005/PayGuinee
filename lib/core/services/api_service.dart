import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Service API pour communiquer avec le backend PayGuinee
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Configuration
  // Pour le developpement local, utilisez l'IP de votre ordinateur
  // Pour la production, utilisez votre domaine
  static const String _baseUrl = 'http://10.0.2.2:3000'; // Android emulator
  // static const String _baseUrl = 'http://localhost:3000'; // iOS simulator
  // static const String _baseUrl = 'https://api.payguinee.com'; // Production

  static const Duration _timeout = Duration(seconds: 30);

  String? _authToken;
  Map<String, dynamic>? _currentUser;

  // Getters
  bool get isAuthenticated => _authToken != null;
  Map<String, dynamic>? get currentUser => _currentUser;

  /// Initialiser le service (charger le token sauvegarde)
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString('auth_token');
    final userJson = prefs.getString('current_user');
    if (userJson != null) {
      _currentUser = json.decode(userJson);
    }
  }

  /// Headers pour les requetes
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

  /// Sauvegarder le token et l'utilisateur
  Future<void> _saveAuth(String token, Map<String, dynamic> user) async {
    _authToken = token;
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('current_user', json.encode(user));
  }

  /// Effacer l'authentification
  Future<void> _clearAuth() async {
    _authToken = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('current_user');
  }

  // ==========================================================================
  // AUTHENTIFICATION
  // ==========================================================================

  /// Inscription
  Future<ApiResponse> register({
    required String phone,
    required String password,
    required String name,
    String? email,
  }) async {
    // Split name into first and last name
    final parts = name.split(' ');
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    return _post('/api/auth/register', {
      'phone': phone,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
      if (email != null) 'email': email,
    }, authenticate: false);
  }

  /// Verifier OTP
  Future<ApiResponse> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await _post('/api/auth/verify-otp', {
      'phone': phone,
      'otp': otp,
    }, authenticate: false);

    if (response.success && response.data != null) {
      final token = response.data!['token'] as String?;
      final user = response.data!['user'] as Map<String, dynamic>?;
      if (token != null && user != null) {
        await _saveAuth(token, user);
      }
    }

    return response;
  }

  /// Renvoyer OTP
  Future<ApiResponse> resendOtp({
    required String phone,
  }) async {
    return _post('/api/auth/resend-otp', {
      'phone': phone,
    }, authenticate: false);
  }

  /// Connexion
  Future<ApiResponse> login({
    required String phone,
    required String password,
  }) async {
    final response = await _post('/api/auth/login', {
      'phone': phone,
      'password': password,
    }, authenticate: false);

    if (response.success && response.data != null) {
      final token = response.data!['token'] as String;
      final user = response.data!['user'] as Map<String, dynamic>;
      await _saveAuth(token, user);
    }

    return response;
  }

  /// Deconnexion
  Future<void> logout() async {
    try {
      await _post('/api/auth/logout', {});
    } finally {
      await _clearAuth();
    }
  }

  /// Supprimer le compte
  Future<ApiResponse> deleteAccount() async {
    try {
      final response = await _delete('/api/auth/delete-account');
      await _clearAuth();
      return response;
    } catch (e) {
      await _clearAuth();
      return ApiResponse.error('Erreur: $e');
    }
  }

  /// Obtenir l'utilisateur courant
  Future<ApiResponse> getCurrentUser() async {
    return _get('/api/auth/me');
  }

  // ==========================================================================
  // PROFIL UTILISATEUR
  // ==========================================================================

  /// Mettre a jour le profil
  Future<ApiResponse> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
  }) async {
    return _put('/api/users/profile', {
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (email != null) 'email': email,
    });
  }

  /// Mettre a jour les numeros mobile money
  Future<ApiResponse> updateMobileMoneyNumbers({
    String? orangeMoneyNumber,
    String? mtnMomoNumber,
  }) async {
    return _put('/api/users/mobile-money', {
      if (orangeMoneyNumber != null) 'orangeMoneyNumber': orangeMoneyNumber,
      if (mtnMomoNumber != null) 'mtnMomoNumber': mtnMomoNumber,
    });
  }

  /// Devenir marchand
  Future<ApiResponse> becomeMerchant({
    required String businessName,
    String? orangeMoneyNumber,
    String? mtnMomoNumber,
  }) async {
    return _post('/api/users/become-merchant', {
      'businessName': businessName,
      if (orangeMoneyNumber != null) 'orangeMoneyNumber': orangeMoneyNumber,
      if (mtnMomoNumber != null) 'mtnMomoNumber': mtnMomoNumber,
    });
  }

  // ==========================================================================
  // TRANSACTIONS
  // ==========================================================================

  /// Creer un paiement QR
  Future<ApiResponse> createQrPayment({
    required int amount,
    required String merchantCode,
    String? description,
  }) async {
    return _post('/api/transactions/qr-payment', {
      'amount': amount,
      'merchantCode': merchantCode,
      if (description != null) 'description': description,
    });
  }

  /// Payer avec mobile money
  Future<ApiResponse> payWithMobileMoney({
    required String transactionId,
    required String phone,
    String? provider,
  }) async {
    return _post('/api/transactions/$transactionId/pay/mobile-money', {
      'phone': phone,
      if (provider != null) 'provider': provider,
    });
  }

  /// Initialiser paiement Flutterwave
  Future<ApiResponse> initFlutterwavePayment({
    required String transactionId,
    String? email,
    String? phone,
  }) async {
    return _post('/api/transactions/$transactionId/pay/flutterwave', {
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
    });
  }

  /// Obtenir une transaction
  Future<ApiResponse> getTransaction(String id) async {
    return _get('/api/transactions/$id');
  }

  /// Lister les transactions
  Future<ApiResponse> getTransactions({
    int page = 1,
    int limit = 20,
    String? status,
    String? type,
  }) async {
    final params = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (status != null) 'status': status,
      if (type != null) 'type': type,
    };
    return _get('/api/transactions', queryParams: params);
  }

  // ==========================================================================
  // TRANSFERTS INTERNATIONAUX
  // ==========================================================================

  /// Obtenir une estimation de transfert
  Future<ApiResponse> getTransferEstimate({
    required double amount,
    required String fromCountry,
    required String toCountry,
  }) async {
    return _post('/api/transfers/estimate', {
      'amount': amount,
      'fromCountry': fromCountry,
      'toCountry': toCountry,
    }, authenticate: false);
  }

  /// Envoyer de l'argent a l'international
  Future<ApiResponse> sendMoney({
    required String recipientName,
    required String recipientPhone,
    required String recipientCountry,
    required int amount,
    String? payoutMethod,
    String? note,
  }) async {
    return _post('/api/transfers/send', {
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'recipientCountry': recipientCountry,
      'amount': amount,
      if (payoutMethod != null) 'payoutMethod': payoutMethod,
      if (note != null) 'note': note,
    });
  }

  /// Payer un transfert
  Future<ApiResponse> payTransfer({
    required String transferId,
    required String paymentMethod,
    String? phone,
  }) async {
    return _post('/api/transfers/$transferId/pay', {
      'paymentMethod': paymentMethod,
      if (phone != null) 'phone': phone,
    });
  }

  /// Recevoir un transfert
  Future<ApiResponse> receiveTransfer({
    required String pickupCode,
    required String recipientPhone,
    required String payoutMethod,
  }) async {
    return _post('/api/transfers/receive', {
      'pickupCode': pickupCode,
      'recipientPhone': recipientPhone,
      'payoutMethod': payoutMethod,
    }, authenticate: false);
  }

  /// Rechercher un transfert par code
  Future<ApiResponse> lookupTransfer(String pickupCode) async {
    return _get('/api/transfers/lookup/$pickupCode', authenticate: false);
  }

  /// Lister les transferts
  Future<ApiResponse> getTransfers({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
  }) async {
    final params = {
      'page': page.toString(),
      'limit': limit.toString(),
      if (type != null) 'type': type,
      if (status != null) 'status': status,
    };
    return _get('/api/transfers', queryParams: params);
  }

  // ==========================================================================
  // TAUX DE CHANGE
  // ==========================================================================

  /// Obtenir les taux de change
  Future<ApiResponse> getExchangeRates() async {
    return _get('/api/exchange-rates', authenticate: false);
  }

  /// Convertir un montant
  Future<ApiResponse> convertCurrency({
    required double amount,
    required String from,
    required String to,
  }) async {
    return _get('/api/exchange-rates/convert', queryParams: {
      'amount': amount.toString(),
      'from': from,
      'to': to,
    }, authenticate: false);
  }

  // ==========================================================================
  // MARCHANDS
  // ==========================================================================

  /// Obtenir les infos d'un marchand
  Future<ApiResponse> getMerchant(String code) async {
    return _get('/api/merchants/$code', authenticate: false);
  }

  /// Obtenir les stats du marchand
  Future<ApiResponse> getMerchantStats() async {
    return _get('/api/merchants/me/stats');
  }

  /// Obtenir les transactions du marchand
  Future<ApiResponse> getMerchantTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    return _get('/api/merchants/me/transactions', queryParams: {
      'page': page.toString(),
      'limit': limit.toString(),
    });
  }

  // ==========================================================================
  // METHODES HTTP PRIVEES
  // ==========================================================================

  Future<ApiResponse> _get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool authenticate = true,
  }) async {
    try {
      var uri = Uri.parse('$_baseUrl$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }

      final response = await http
          .get(uri, headers: authenticate ? _headers : {'Accept': 'application/json'})
          .timeout(_timeout);

      return _handleResponse(response);
    } on TimeoutException {
      return ApiResponse.error('Connexion timeout. Verifiez votre connexion internet.');
    } catch (e) {
      return ApiResponse.error('Erreur de connexion: $e');
    }
  }

  Future<ApiResponse> _post(
    String endpoint,
    Map<String, dynamic> body, {
    bool authenticate = true,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl$endpoint'),
            headers: authenticate ? _headers : {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: json.encode(body),
          )
          .timeout(_timeout);

      return _handleResponse(response);
    } on TimeoutException {
      return ApiResponse.error('Connexion timeout. Verifiez votre connexion internet.');
    } catch (e) {
      return ApiResponse.error('Erreur de connexion: $e');
    }
  }

  Future<ApiResponse> _put(
    String endpoint,
    Map<String, dynamic> body, {
    bool authenticate = true,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$_baseUrl$endpoint'),
            headers: authenticate ? _headers : {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: json.encode(body),
          )
          .timeout(_timeout);

      return _handleResponse(response);
    } on TimeoutException {
      return ApiResponse.error('Connexion timeout. Verifiez votre connexion internet.');
    } catch (e) {
      return ApiResponse.error('Erreur de connexion: $e');
    }
  }

  Future<ApiResponse> _delete(
    String endpoint, {
    bool authenticate = true,
  }) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$_baseUrl$endpoint'),
            headers: authenticate ? _headers : {'Accept': 'application/json'},
          )
          .timeout(_timeout);

      return _handleResponse(response);
    } on TimeoutException {
      return ApiResponse.error('Connexion timeout. Verifiez votre connexion internet.');
    } catch (e) {
      return ApiResponse.error('Erreur de connexion: $e');
    }
  }

  ApiResponse _handleResponse(http.Response response) {
    try {
      final body = json.decode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse(
          success: body['success'] ?? true,
          data: body['data'],
          message: body['message'],
        );
      }

      // Erreur
      final error = body['error'];
      String errorMessage = 'Erreur inconnue';
      if (error is Map) {
        errorMessage = error['message'] ?? errorMessage;
      } else if (error is String) {
        errorMessage = error;
      }

      return ApiResponse.error(errorMessage);
    } catch (e) {
      return ApiResponse.error('Erreur de parsing: $e');
    }
  }
}

/// Reponse API generique
class ApiResponse {
  final bool success;
  final Map<String, dynamic>? data;
  final String? message;
  final String? error;

  ApiResponse({
    required this.success,
    this.data,
    this.message,
    this.error,
  });

  factory ApiResponse.error(String message) {
    return ApiResponse(
      success: false,
      error: message,
    );
  }
}
