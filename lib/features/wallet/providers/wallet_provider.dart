import 'package:flutter/foundation.dart';
import '../../../data/models/wallet.dart';
import '../../../data/models/wallet_transaction.dart';
import '../../../data/models/user_2fa_settings.dart';
import '../../../core/services/two_factor_service.dart';
import '../services/wallet_service.dart';

/// Provider pour gerer l'etat du portefeuille
class WalletProvider extends ChangeNotifier {
  final WalletService _service = WalletService();
  final TwoFactorService _twoFactorService = TwoFactorService();

  Wallet? _wallet;
  List<WalletTransaction> _transactions = [];
  bool _isLoading = false;
  String? _error;
  String _userPhone = '';

  // 2FA
  bool _requires2FA = false;
  int _pending2FAAmount = 0;

  bool get requires2FA => _requires2FA;
  int get pending2FAAmount => _pending2FAAmount;

  Wallet? get wallet => _wallet;
  List<WalletTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasWallet => _wallet != null;
  int get balance => _wallet?.balance ?? 0;
  String get formattedBalance => _wallet?.formattedBalance ?? '0';
  String get formattedBalanceWithCurrency => _wallet?.formattedBalanceWithCurrency ?? '0 GNF';

  /// Initialiser le portefeuille pour un utilisateur
  Future<void> initialize(String userPhone) async {
    if (_userPhone == userPhone && _wallet != null) return;

    _userPhone = userPhone;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _wallet = await _service.getOrCreateWallet(userPhone);
      await loadTransactions();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Rafraichir le solde
  Future<void> refreshBalance() async {
    if (_userPhone.isEmpty) return;

    try {
      _wallet = await _service.getWallet(_userPhone);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Charger les transactions
  Future<void> loadTransactions({int limit = 50}) async {
    if (_wallet == null) return;

    try {
      _transactions = await _service.getTransactionHistory(_wallet!.id, limit: limit);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Initier un depot
  Future<WalletTransaction?> initiateDeposit({
    required int amount,
    required SourceType source,
    required String phoneNumber,
    String? description,
  }) async {
    if (_wallet == null) return null;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final transaction = await _service.initiateDeposit(
        walletId: _wallet!.id,
        amount: amount,
        source: source,
        phoneNumber: phoneNumber,
        description: description,
      );
      await loadTransactions();
      return transaction;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Confirmer un depot
  Future<bool> confirmDeposit(String transactionId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _wallet = await _service.confirmDeposit(transactionId);
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Initier un retrait
  Future<WalletTransaction?> initiateWithdrawal({
    required int amount,
    required SourceType destination,
    required String phoneNumber,
    String? description,
  }) async {
    if (_wallet == null) return null;

    final fee = _service.calculateWithdrawalFee(amount);

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final transaction = await _service.initiateWithdrawal(
        walletId: _wallet!.id,
        amount: amount,
        destination: destination,
        phoneNumber: phoneNumber,
        fee: fee,
        description: description,
      );
      await refreshBalance();
      await loadTransactions();
      return transaction;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Payer un marchand
  Future<bool> payMerchant({
    required int amount,
    required String merchantCode,
    required String merchantName,
    String? description,
  }) async {
    if (_wallet == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.payMerchant(
        walletId: _wallet!.id,
        amount: amount,
        merchantCode: merchantCode,
        merchantName: merchantName,
        description: description,
      );
      await refreshBalance();
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Transferer vers un autre utilisateur
  Future<bool> transferToUser({
    required int amount,
    required String recipientPhone,
    String? description,
  }) async {
    if (_wallet == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.transferToUser(
        walletId: _wallet!.id,
        amount: amount,
        recipientPhone: recipientPhone,
        description: description,
      );
      await refreshBalance();
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Financer une epargne
  Future<bool> fundSavings({
    required int amount,
    required String savingsGoalId,
    required String savingsGoalName,
  }) async {
    if (_wallet == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.fundSavings(
        walletId: _wallet!.id,
        amount: amount,
        savingsGoalId: savingsGoalId,
        savingsGoalName: savingsGoalName,
      );
      await refreshBalance();
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Acheter du credit
  Future<bool> purchaseAirtime({
    required int amount,
    required String phoneNumber,
    required String operator,
  }) async {
    if (_wallet == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.purchaseAirtime(
        walletId: _wallet!.id,
        amount: amount,
        phoneNumber: phoneNumber,
        operator: operator,
      );
      await refreshBalance();
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Payer une facture
  Future<bool> payBill({
    required int amount,
    required String billProvider,
    required String billReference,
    String? description,
  }) async {
    if (_wallet == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.payBill(
        walletId: _wallet!.id,
        amount: amount,
        billProvider: billProvider,
        billReference: billReference,
        description: description,
      );
      await refreshBalance();
      await loadTransactions();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Calculer les frais de retrait
  int calculateWithdrawalFee(int amount) {
    return _service.calculateWithdrawalFee(amount);
  }

  /// Verifier si le solde est suffisant
  bool hasSufficientBalance(int amount) {
    return balance >= amount;
  }

  /// Effacer l'erreur
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ========== 2FA Integration ==========

  /// Verifier si une verification 2FA est requise pour ce montant
  Future<bool> checkRequires2FA(int amount) async {
    if (_userPhone.isEmpty) return false;
    return await _twoFactorService.requiresVerification(_userPhone, amount);
  }

  /// Obtenir les parametres 2FA de l'utilisateur
  Future<User2FASettings> get2FASettings() async {
    return await _twoFactorService.getSettings(_userPhone);
  }

  /// Marquer qu'une verification 2FA est en attente
  void setPending2FA(int amount) {
    _requires2FA = true;
    _pending2FAAmount = amount;
    notifyListeners();
  }

  /// Effacer l'etat 2FA en attente
  void clear2FAState() {
    _requires2FA = false;
    _pending2FAAmount = 0;
    notifyListeners();
  }

  /// Obtenir le telephone de l'utilisateur
  String get userPhone => _userPhone;
}
