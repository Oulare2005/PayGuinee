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
      version: 5,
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

    // Contacts table
    await db.execute('''
      CREATE TABLE contacts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL UNIQUE,
        country TEXT,
        country_code TEXT,
        is_favorite INTEGER DEFAULT 0,
        transaction_count INTEGER DEFAULT 0,
        last_transaction TEXT,
        created_at TEXT NOT NULL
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
    await db.execute(
        'CREATE INDEX idx_contacts_phone ON contacts(phone)');
    await db.execute(
        'CREATE INDEX idx_contacts_favorite ON contacts(is_favorite)');

    // Wallets table
    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        user_phone TEXT NOT NULL UNIQUE,
        balance INTEGER NOT NULL DEFAULT 0,
        currency TEXT DEFAULT 'GNF',
        is_active INTEGER DEFAULT 1,
        pin_hash TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Wallet transactions table
    await db.execute('''
      CREATE TABLE wallet_transactions (
        id TEXT PRIMARY KEY,
        wallet_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        currency TEXT DEFAULT 'GNF',
        status TEXT DEFAULT 'pending',
        source_type TEXT,
        source_reference TEXT,
        destination_type TEXT,
        destination_reference TEXT,
        description TEXT,
        fee INTEGER DEFAULT 0,
        balance_before INTEGER,
        balance_after INTEGER,
        metadata TEXT,
        created_at TEXT NOT NULL,
        completed_at TEXT,
        synced INTEGER DEFAULT 0,
        FOREIGN KEY (wallet_id) REFERENCES wallets(id)
      )
    ''');

    // Wallet indexes
    await db.execute(
        'CREATE INDEX idx_wallets_user_phone ON wallets(user_phone)');
    await db.execute(
        'CREATE INDEX idx_wallet_transactions_wallet_id ON wallet_transactions(wallet_id)');
    await db.execute(
        'CREATE INDEX idx_wallet_transactions_status ON wallet_transactions(status)');
    await db.execute(
        'CREATE INDEX idx_wallet_transactions_created_at ON wallet_transactions(created_at)');

    // Two-factor codes table
    await db.execute('''
      CREATE TABLE two_factor_codes (
        id TEXT PRIMARY KEY,
        user_phone TEXT NOT NULL,
        code TEXT NOT NULL,
        type TEXT NOT NULL,
        purpose TEXT NOT NULL,
        transaction_id TEXT,
        expires_at TEXT NOT NULL,
        verified INTEGER DEFAULT 0,
        attempts INTEGER DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // User 2FA settings table
    await db.execute('''
      CREATE TABLE user_2fa_settings (
        id TEXT PRIMARY KEY,
        user_phone TEXT NOT NULL UNIQUE,
        email TEXT,
        sms_enabled INTEGER DEFAULT 1,
        email_enabled INTEGER DEFAULT 1,
        biometric_enabled INTEGER DEFAULT 0,
        transaction_threshold INTEGER DEFAULT 500000,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 2FA indexes
    await db.execute(
        'CREATE INDEX idx_two_factor_codes_user_phone ON two_factor_codes(user_phone)');
    await db.execute(
        'CREATE INDEX idx_two_factor_codes_type ON two_factor_codes(type)');
    await db.execute(
        'CREATE INDEX idx_two_factor_codes_purpose ON two_factor_codes(purpose)');
    await db.execute(
        'CREATE INDEX idx_user_2fa_settings_user_phone ON user_2fa_settings(user_phone)');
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

    if (oldVersion < 3) {
      // Add contacts table if upgrading from version 2
      await db.execute('''
        CREATE TABLE IF NOT EXISTS contacts (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          phone TEXT NOT NULL UNIQUE,
          country TEXT,
          country_code TEXT,
          is_favorite INTEGER DEFAULT 0,
          transaction_count INTEGER DEFAULT 0,
          last_transaction TEXT,
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_contacts_phone ON contacts(phone)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_contacts_favorite ON contacts(is_favorite)');
    }

    if (oldVersion < 4) {
      // Add wallets table if upgrading from version 3
      await db.execute('''
        CREATE TABLE IF NOT EXISTS wallets (
          id TEXT PRIMARY KEY,
          user_phone TEXT NOT NULL UNIQUE,
          balance INTEGER NOT NULL DEFAULT 0,
          currency TEXT DEFAULT 'GNF',
          is_active INTEGER DEFAULT 1,
          pin_hash TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // Add wallet_transactions table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS wallet_transactions (
          id TEXT PRIMARY KEY,
          wallet_id TEXT NOT NULL,
          type TEXT NOT NULL,
          amount INTEGER NOT NULL,
          currency TEXT DEFAULT 'GNF',
          status TEXT DEFAULT 'pending',
          source_type TEXT,
          source_reference TEXT,
          destination_type TEXT,
          destination_reference TEXT,
          description TEXT,
          fee INTEGER DEFAULT 0,
          balance_before INTEGER,
          balance_after INTEGER,
          metadata TEXT,
          created_at TEXT NOT NULL,
          completed_at TEXT,
          synced INTEGER DEFAULT 0,
          FOREIGN KEY (wallet_id) REFERENCES wallets(id)
        )
      ''');

      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_wallets_user_phone ON wallets(user_phone)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_wallet_transactions_wallet_id ON wallet_transactions(wallet_id)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_wallet_transactions_status ON wallet_transactions(status)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_wallet_transactions_created_at ON wallet_transactions(created_at)');
    }

    if (oldVersion < 5) {
      // Add two_factor_codes table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS two_factor_codes (
          id TEXT PRIMARY KEY,
          user_phone TEXT NOT NULL,
          code TEXT NOT NULL,
          type TEXT NOT NULL,
          purpose TEXT NOT NULL,
          transaction_id TEXT,
          expires_at TEXT NOT NULL,
          verified INTEGER DEFAULT 0,
          attempts INTEGER DEFAULT 0,
          created_at TEXT NOT NULL
        )
      ''');

      // Add user_2fa_settings table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS user_2fa_settings (
          id TEXT PRIMARY KEY,
          user_phone TEXT NOT NULL UNIQUE,
          email TEXT,
          sms_enabled INTEGER DEFAULT 1,
          email_enabled INTEGER DEFAULT 1,
          biometric_enabled INTEGER DEFAULT 0,
          transaction_threshold INTEGER DEFAULT 500000,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // 2FA indexes
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_two_factor_codes_user_phone ON two_factor_codes(user_phone)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_two_factor_codes_type ON two_factor_codes(type)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_two_factor_codes_purpose ON two_factor_codes(purpose)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_user_2fa_settings_user_phone ON user_2fa_settings(user_phone)');
    }
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  /// Supprimer completement la base de donnees
  static Future<void> deleteDb() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'payguinee.db');
    await deleteDatabase(path);
  }
}
