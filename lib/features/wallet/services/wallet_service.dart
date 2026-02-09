import '../../../data/models/wallet.dart';
import '../../../data/models/wallet_transaction.dart';
import '../../../data/repositories/wallet_repository.dart';

/// Service pour gerer les operations du portefeuille
class WalletService {
  final WalletRepository _repository = WalletRepository();

  /// Recuperer ou creer un portefeuille pour un utilisateur
  Future<Wallet> getOrCreateWallet(String userPhone) async {
    return _repository.getOrCreate(userPhone);
  }

  /// Recuperer le portefeuille d'un utilisateur
  Future<Wallet?> getWallet(String userPhone) async {
    return _repository.getByPhone(userPhone);
  }

  /// Initier un depot depuis mobile money
  Future<WalletTransaction> initiateDeposit({
    required String walletId,
    required int amount,
    required SourceType source,
    required String phoneNumber,
    String? description,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    return _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.deposit,
      amount: amount,
      sourceType: source,
      sourceReference: phoneNumber,
      description: description ?? 'Depot depuis ${source.displayName}',
      balanceBefore: wallet.balance,
    );
  }

  /// Confirmer un depot (apres paiement mobile money)
  Future<Wallet> confirmDeposit(String transactionId) async {
    final transaction = await _repository.getTransactionById(transactionId);
    if (transaction == null) {
      throw Exception('Transaction introuvable');
    }

    if (transaction.status != WalletTransactionStatus.pending) {
      throw Exception('Transaction deja traitee');
    }

    final wallet = await _repository.getById(transaction.walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    // Mettre a jour le solde
    final newBalance = wallet.balance + transaction.amount;
    await _repository.updateBalance(wallet.id, newBalance);

    // Completer la transaction
    await _repository.completeTransaction(transactionId, balanceAfter: newBalance);

    return wallet.copyWith(balance: newBalance);
  }

  /// Initier un retrait vers mobile money
  Future<WalletTransaction> initiateWithdrawal({
    required String walletId,
    required int amount,
    required SourceType destination,
    required String phoneNumber,
    int fee = 0,
    String? description,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    final totalAmount = amount + fee;
    if (wallet.balance < totalAmount) {
      throw Exception('Solde insuffisant');
    }

    // Debiter immediatement le portefeuille
    final newBalance = wallet.balance - totalAmount;
    await _repository.updateBalance(walletId, newBalance);

    return _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.withdraw,
      amount: amount,
      fee: fee,
      destinationType: destination,
      destinationReference: phoneNumber,
      description: description ?? 'Retrait vers ${destination.displayName}',
      balanceBefore: wallet.balance,
      balanceAfter: newBalance,
    );
  }

  /// Confirmer un retrait
  Future<void> confirmWithdrawal(String transactionId) async {
    await _repository.completeTransaction(transactionId);
  }

  /// Echouer un retrait et rembourser
  Future<Wallet> failWithdrawal(String transactionId) async {
    final transaction = await _repository.getTransactionById(transactionId);
    if (transaction == null) {
      throw Exception('Transaction introuvable');
    }

    final wallet = await _repository.getById(transaction.walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    // Rembourser le montant + frais
    final refundAmount = transaction.amount + transaction.fee;
    final newBalance = wallet.balance + refundAmount;
    await _repository.updateBalance(wallet.id, newBalance);

    await _repository.failTransaction(transactionId);

    return wallet.copyWith(balance: newBalance);
  }

  /// Payer un marchand
  Future<WalletTransaction> payMerchant({
    required String walletId,
    required int amount,
    required String merchantCode,
    required String merchantName,
    String? description,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    if (wallet.balance < amount) {
      throw Exception('Solde insuffisant');
    }

    // Debiter le portefeuille
    final newBalance = wallet.balance - amount;
    await _repository.updateBalance(walletId, newBalance);

    final transaction = await _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.payment,
      amount: amount,
      destinationType: SourceType.wallet,
      destinationReference: merchantCode,
      description: description ?? 'Paiement $merchantName',
      balanceBefore: wallet.balance,
      balanceAfter: newBalance,
      metadata: {'merchant_name': merchantName, 'merchant_code': merchantCode},
    );

    // Completer immediatement le paiement
    await _repository.completeTransaction(transaction.id, balanceAfter: newBalance);

    return transaction;
  }

  /// Transferer vers un autre utilisateur
  Future<WalletTransaction> transferToUser({
    required String walletId,
    required int amount,
    required String recipientPhone,
    String? description,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    if (wallet.balance < amount) {
      throw Exception('Solde insuffisant');
    }

    // Recuperer ou creer le portefeuille du destinataire
    final recipientWallet = await _repository.getOrCreate(recipientPhone);

    // Debiter l'expediteur
    final senderNewBalance = wallet.balance - amount;
    await _repository.updateBalance(walletId, senderNewBalance);

    // Crediter le destinataire
    final recipientNewBalance = recipientWallet.balance + amount;
    await _repository.updateBalance(recipientWallet.id, recipientNewBalance);

    // Creer la transaction sortante
    final outTransaction = await _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.transferOut,
      amount: amount,
      destinationType: SourceType.wallet,
      destinationReference: recipientPhone,
      description: description ?? 'Transfert vers $recipientPhone',
      balanceBefore: wallet.balance,
      balanceAfter: senderNewBalance,
    );

    // Creer la transaction entrante pour le destinataire
    await _repository.createTransaction(
      walletId: recipientWallet.id,
      type: WalletTransactionType.transferIn,
      amount: amount,
      sourceType: SourceType.wallet,
      sourceReference: wallet.userPhone,
      description: description ?? 'Transfert de ${wallet.userPhone}',
      balanceBefore: recipientWallet.balance,
      balanceAfter: recipientNewBalance,
    );

    // Completer les transactions
    await _repository.completeTransaction(outTransaction.id, balanceAfter: senderNewBalance);

    return outTransaction;
  }

  /// Financer une epargne
  Future<WalletTransaction> fundSavings({
    required String walletId,
    required int amount,
    required String savingsGoalId,
    required String savingsGoalName,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    if (wallet.balance < amount) {
      throw Exception('Solde insuffisant');
    }

    // Debiter le portefeuille
    final newBalance = wallet.balance - amount;
    await _repository.updateBalance(walletId, newBalance);

    final transaction = await _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.savings,
      amount: amount,
      description: 'Epargne: $savingsGoalName',
      balanceBefore: wallet.balance,
      balanceAfter: newBalance,
      metadata: {'savings_goal_id': savingsGoalId, 'savings_goal_name': savingsGoalName},
    );

    await _repository.completeTransaction(transaction.id, balanceAfter: newBalance);

    return transaction;
  }

  /// Acheter du credit telephone
  Future<WalletTransaction> purchaseAirtime({
    required String walletId,
    required int amount,
    required String phoneNumber,
    required String operator,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    if (wallet.balance < amount) {
      throw Exception('Solde insuffisant');
    }

    // Debiter le portefeuille
    final newBalance = wallet.balance - amount;
    await _repository.updateBalance(walletId, newBalance);

    final transaction = await _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.airtime,
      amount: amount,
      destinationReference: phoneNumber,
      description: 'Credit $operator pour $phoneNumber',
      balanceBefore: wallet.balance,
      balanceAfter: newBalance,
      metadata: {'operator': operator, 'phone': phoneNumber},
    );

    await _repository.completeTransaction(transaction.id, balanceAfter: newBalance);

    return transaction;
  }

  /// Payer une facture
  Future<WalletTransaction> payBill({
    required String walletId,
    required int amount,
    required String billProvider,
    required String billReference,
    String? description,
  }) async {
    final wallet = await _repository.getById(walletId);
    if (wallet == null) {
      throw Exception('Portefeuille introuvable');
    }

    if (wallet.balance < amount) {
      throw Exception('Solde insuffisant');
    }

    // Debiter le portefeuille
    final newBalance = wallet.balance - amount;
    await _repository.updateBalance(walletId, newBalance);

    final transaction = await _repository.createTransaction(
      walletId: walletId,
      type: WalletTransactionType.bill,
      amount: amount,
      destinationReference: billReference,
      description: description ?? 'Facture $billProvider',
      balanceBefore: wallet.balance,
      balanceAfter: newBalance,
      metadata: {'provider': billProvider, 'reference': billReference},
    );

    await _repository.completeTransaction(transaction.id, balanceAfter: newBalance);

    return transaction;
  }

  /// Recuperer l'historique des transactions
  Future<List<WalletTransaction>> getTransactionHistory(
    String walletId, {
    int limit = 50,
    int offset = 0,
  }) async {
    return _repository.getTransactions(walletId, limit: limit, offset: offset);
  }

  /// Recuperer les transactions recentes
  Future<List<WalletTransaction>> getRecentTransactions(String walletId) async {
    return _repository.getRecentTransactions(walletId);
  }

  /// Calculer les frais de retrait
  int calculateWithdrawalFee(int amount) {
    // 1% avec minimum 500 GNF et maximum 5000 GNF
    final fee = (amount * 0.01).round();
    if (fee < 500) return 500;
    if (fee > 5000) return 5000;
    return fee;
  }
}
