import 'dart:convert';
import '../db/app_database.dart';
import '../models/wallet.dart';
import '../models/wallet_transaction.dart';

/// Repository pour gerer les operations sur les portefeuilles
class WalletRepository {
  final AppDatabase _db = AppDatabase.instance;

  /// Creer un nouveau portefeuille
  Future<Wallet> createWallet(String userPhone) async {
    final db = await _db.database;
    final now = DateTime.now();
    final wallet = Wallet(
      id: '${now.millisecondsSinceEpoch}',
      userPhone: userPhone,
      balance: 0,
      currency: 'GNF',
      isActive: true,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert('wallets', wallet.toMap());
    return wallet;
  }

  /// Recuperer un portefeuille par numero de telephone
  Future<Wallet?> getByPhone(String phone) async {
    final db = await _db.database;
    final results = await db.query(
      'wallets',
      where: 'user_phone = ?',
      whereArgs: [phone],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return Wallet.fromMap(results.first);
  }

  /// Recuperer ou creer un portefeuille
  Future<Wallet> getOrCreate(String phone) async {
    final existing = await getByPhone(phone);
    if (existing != null) return existing;
    return createWallet(phone);
  }

  /// Recuperer un portefeuille par ID
  Future<Wallet?> getById(String id) async {
    final db = await _db.database;
    final results = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) return null;
    return Wallet.fromMap(results.first);
  }

  /// Mettre a jour le solde d'un portefeuille
  Future<void> updateBalance(String walletId, int newBalance) async {
    final db = await _db.database;
    await db.update(
      'wallets',
      {
        'balance': newBalance,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [walletId],
    );
  }

  /// Mettre a jour le PIN
  Future<void> updatePin(String walletId, String pinHash) async {
    final db = await _db.database;
    await db.update(
      'wallets',
      {
        'pin_hash': pinHash,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [walletId],
    );
  }

  /// Creer une transaction
  Future<WalletTransaction> createTransaction({
    required String walletId,
    required WalletTransactionType type,
    required int amount,
    SourceType? sourceType,
    String? sourceReference,
    SourceType? destinationType,
    String? destinationReference,
    String? description,
    int fee = 0,
    int? balanceBefore,
    int? balanceAfter,
    Map<String, dynamic>? metadata,
  }) async {
    final db = await _db.database;
    final now = DateTime.now();

    final transaction = WalletTransaction(
      id: '${now.millisecondsSinceEpoch}',
      walletId: walletId,
      type: type,
      amount: amount,
      currency: 'GNF',
      status: WalletTransactionStatus.pending,
      sourceType: sourceType,
      sourceReference: sourceReference,
      destinationType: destinationType,
      destinationReference: destinationReference,
      description: description,
      fee: fee,
      balanceBefore: balanceBefore,
      balanceAfter: balanceAfter,
      metadata: metadata,
      createdAt: now,
    );

    final map = transaction.toMap();
    if (metadata != null) {
      map['metadata'] = json.encode(metadata);
    }

    await db.insert('wallet_transactions', map);
    return transaction;
  }

  /// Completer une transaction
  Future<WalletTransaction?> completeTransaction(String transactionId, {int? balanceAfter}) async {
    final db = await _db.database;
    final now = DateTime.now();

    final updateData = <String, dynamic>{
      'status': WalletTransactionStatus.completed.value,
      'completed_at': now.toIso8601String(),
    };

    if (balanceAfter != null) {
      updateData['balance_after'] = balanceAfter;
    }

    await db.update(
      'wallet_transactions',
      updateData,
      where: 'id = ?',
      whereArgs: [transactionId],
    );

    return getTransactionById(transactionId);
  }

  /// Echouer une transaction
  Future<void> failTransaction(String transactionId, {String? errorMessage}) async {
    final db = await _db.database;

    await db.update(
      'wallet_transactions',
      {
        'status': WalletTransactionStatus.failed.value,
        'completed_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  /// Annuler une transaction
  Future<void> cancelTransaction(String transactionId) async {
    final db = await _db.database;

    await db.update(
      'wallet_transactions',
      {
        'status': WalletTransactionStatus.cancelled.value,
        'completed_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  /// Recuperer une transaction par ID
  Future<WalletTransaction?> getTransactionById(String id) async {
    final db = await _db.database;
    final results = await db.query(
      'wallet_transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) return null;

    final map = Map<String, dynamic>.from(results.first);
    if (map['metadata'] != null && map['metadata'] is String) {
      map['metadata'] = json.decode(map['metadata'] as String);
    }

    return WalletTransaction.fromMap(map);
  }

  /// Recuperer l'historique des transactions d'un portefeuille
  Future<List<WalletTransaction>> getTransactions(
    String walletId, {
    WalletTransactionType? type,
    WalletTransactionStatus? status,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await _db.database;

    String where = 'wallet_id = ?';
    final whereArgs = <dynamic>[walletId];

    if (type != null) {
      where += ' AND type = ?';
      whereArgs.add(type.value);
    }

    if (status != null) {
      where += ' AND status = ?';
      whereArgs.add(status.value);
    }

    final results = await db.query(
      'wallet_transactions',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );

    return results.map((map) {
      final m = Map<String, dynamic>.from(map);
      if (m['metadata'] != null && m['metadata'] is String) {
        m['metadata'] = json.decode(m['metadata'] as String);
      }
      return WalletTransaction.fromMap(m);
    }).toList();
  }

  /// Recuperer les transactions recentes
  Future<List<WalletTransaction>> getRecentTransactions(String walletId, {int limit = 10}) async {
    return getTransactions(walletId, limit: limit);
  }

  /// Recuperer les transactions en attente
  Future<List<WalletTransaction>> getPendingTransactions(String walletId) async {
    return getTransactions(walletId, status: WalletTransactionStatus.pending);
  }

  /// Calculer le total des transactions par type
  Future<int> getTotalByType(String walletId, WalletTransactionType type) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      '''
      SELECT SUM(amount) as total FROM wallet_transactions
      WHERE wallet_id = ? AND type = ? AND status = ?
      ''',
      [walletId, type.value, WalletTransactionStatus.completed.value],
    );

    return (result.first['total'] as int?) ?? 0;
  }
}
