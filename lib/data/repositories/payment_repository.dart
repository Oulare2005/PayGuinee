import 'package:sqflite/sqflite.dart';
import '../db/app_database.dart';
import '../models/payment.dart';

class PaymentRepository {
  final AppDatabase _db;

  PaymentRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;

  Future<Database> get _database => _db.database;

  /// Create a new payment
  Future<Payment> create(Payment payment) async {
    final db = await _database;
    await db.insert(
      'payments',
      payment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return payment;
  }

  /// Get payment by ID
  Future<Payment?> getById(String id) async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Payment.fromMap(maps.first);
  }

  /// Get all payments for a sale
  Future<List<Payment>> getBySaleId(String saleId) async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'created_at DESC',
    );

    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get the latest payment for a sale
  Future<Payment?> getLatestBySaleId(String saleId) async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Payment.fromMap(maps.first);
  }

  /// Update payment status
  Future<Payment?> updateStatus({
    required String id,
    required PaymentStatus status,
    String? providerTxId,
    String? errorCode,
    String? errorMessage,
    DateTime? completedAt,
  }) async {
    final db = await _database;
    final updates = <String, dynamic>{
      'status': status.value,
    };

    if (providerTxId != null) {
      updates['provider_tx_id'] = providerTxId;
    }
    if (errorCode != null) {
      updates['error_code'] = errorCode;
    }
    if (errorMessage != null) {
      updates['error_message'] = errorMessage;
    }
    if (completedAt != null || status.isTerminal) {
      updates['completed_at'] =
          (completedAt ?? DateTime.now()).toIso8601String();
    }

    await db.update(
      'payments',
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );

    return getById(id);
  }

  /// Mark payment as synced
  Future<void> markSynced(String id) async {
    final db = await _database;
    await db.update(
      'payments',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Mark multiple payments as synced
  Future<void> markMultipleSynced(List<String> ids) async {
    if (ids.isEmpty) return;

    final db = await _database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE payments SET synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  /// Get all pending payments
  Future<List<Payment>> getPending() async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'status IN (?, ?)',
      whereArgs: [PaymentStatus.pending.value, PaymentStatus.processing.value],
      orderBy: 'created_at ASC',
    );

    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get all unsynced payments
  Future<List<Payment>> getUnsynced() async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'synced = 0',
      orderBy: 'created_at ASC',
    );

    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get payments by status
  Future<List<Payment>> getByStatus(PaymentStatus status) async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      where: 'status = ?',
      whereArgs: [status.value],
      orderBy: 'created_at DESC',
    );

    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Get all payments with pagination
  Future<List<Payment>> getAll({int limit = 50, int offset = 0}) async {
    final db = await _database;
    final maps = await db.query(
      'payments',
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Payment.fromMap(map)).toList();
  }

  /// Delete a payment
  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(
      'payments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Count payments by status
  Future<int> countByStatus(PaymentStatus status) async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM payments WHERE status = ?',
      [status.value],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Get total amount of completed payments
  Future<int> getTotalCompletedAmount() async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM payments WHERE status = ?',
      [PaymentStatus.completed.value],
    );
    return result.first['total'] as int? ?? 0;
  }
}
