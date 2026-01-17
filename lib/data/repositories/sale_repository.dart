import 'package:sqflite/sqflite.dart';
import '../db/app_database.dart';
import '../models/sale.dart';

class SaleRepository {
  final AppDatabase _db;

  SaleRepository({AppDatabase? db}) : _db = db ?? AppDatabase.instance;

  Future<Database> get _database => _db.database;

  /// Create a new sale
  Future<Sale> create(Sale sale) async {
    final db = await _database;
    await db.insert(
      'sales',
      sale.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return sale;
  }

  /// Get sale by ID
  Future<Sale?> getById(String id) async {
    final db = await _database;
    final maps = await db.query(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Sale.fromMap(maps.first);
  }

  /// Update sale status
  Future<Sale?> updateStatus({
    required String id,
    required SaleStatus status,
    DateTime? completedAt,
  }) async {
    final db = await _database;
    final updates = <String, dynamic>{
      'status': status.value,
    };

    if (completedAt != null ||
        status == SaleStatus.completed ||
        status == SaleStatus.cancelled) {
      updates['completed_at'] =
          (completedAt ?? DateTime.now()).toIso8601String();
    }

    await db.update(
      'sales',
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );

    return getById(id);
  }

  /// Mark sale as synced
  Future<void> markSynced(String id) async {
    final db = await _database;
    await db.update(
      'sales',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Mark multiple sales as synced
  Future<void> markMultipleSynced(List<String> ids) async {
    if (ids.isEmpty) return;

    final db = await _database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE sales SET synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  /// Get all unsynced sales
  Future<List<Sale>> getUnsynced() async {
    final db = await _database;
    final maps = await db.query(
      'sales',
      where: 'synced = 0',
      orderBy: 'created_at ASC',
    );

    return maps.map((map) => Sale.fromMap(map)).toList();
  }

  /// Get sales by merchant
  Future<List<Sale>> getByMerchantId(String merchantId) async {
    final db = await _database;
    final maps = await db.query(
      'sales',
      where: 'merchant_id = ?',
      whereArgs: [merchantId],
      orderBy: 'created_at DESC',
    );

    return maps.map((map) => Sale.fromMap(map)).toList();
  }

  /// Get all sales with pagination
  Future<List<Sale>> getAll({int limit = 50, int offset = 0}) async {
    final db = await _database;
    final maps = await db.query(
      'sales',
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => Sale.fromMap(map)).toList();
  }

  /// Delete a sale
  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get total amount of completed sales
  Future<int> getTotalCompletedAmount() async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM sales WHERE status = ?',
      [SaleStatus.completed.value],
    );
    return result.first['total'] as int? ?? 0;
  }
}
