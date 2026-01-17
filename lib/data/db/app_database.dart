import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  static Database? _database;

  AppDatabase._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'payguinee.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Sales table
    await db.execute('''
      CREATE TABLE sales (
        id TEXT PRIMARY KEY,
        merchant_id TEXT NOT NULL,
        amount INTEGER NOT NULL,
        currency TEXT DEFAULT 'GNF',
        description TEXT,
        status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        completed_at TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    // Merchants table
    await db.execute('''
      CREATE TABLE merchants (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        merchant_code TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Payments table
    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        sale_id TEXT NOT NULL,
        provider TEXT NOT NULL,
        provider_tx_id TEXT,
        amount INTEGER NOT NULL,
        currency TEXT DEFAULT 'GNF',
        status TEXT DEFAULT 'pending',
        payment_method TEXT NOT NULL,
        phone_number TEXT,
        error_code TEXT,
        error_message TEXT,
        created_at TEXT NOT NULL,
        completed_at TEXT,
        synced INTEGER DEFAULT 0,
        FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE
      )
    ''');

    // Create indexes
    await db.execute(
        'CREATE INDEX idx_payments_sale_id ON payments(sale_id)');
    await db.execute(
        'CREATE INDEX idx_payments_status ON payments(status)');
    await db.execute(
        'CREATE INDEX idx_payments_synced ON payments(synced)');
    await db.execute(
        'CREATE INDEX idx_sales_synced ON sales(synced)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add payments table if upgrading from version 1
      await db.execute('''
        CREATE TABLE IF NOT EXISTS payments (
          id TEXT PRIMARY KEY,
          sale_id TEXT NOT NULL,
          provider TEXT NOT NULL,
          provider_tx_id TEXT,
          amount INTEGER NOT NULL,
          currency TEXT DEFAULT 'GNF',
          status TEXT DEFAULT 'pending',
          payment_method TEXT NOT NULL,
          phone_number TEXT,
          error_code TEXT,
          error_message TEXT,
          created_at TEXT NOT NULL,
          completed_at TEXT,
          synced INTEGER DEFAULT 0,
          FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE
        )
      ''');

      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_sale_id ON payments(sale_id)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_payments_synced ON payments(synced)');
    }
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
