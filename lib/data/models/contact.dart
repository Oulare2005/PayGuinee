import 'package:sqflite/sqflite.dart';
import '../db/app_database.dart';

/// Modele de contact favori
class Contact {
  final String? id;
  final String name;
  final String phone;
  final String? country;
  final String? countryCode;
  final bool isFavorite;
  final int transactionCount;
  final DateTime? lastTransaction;
  final DateTime createdAt;

  Contact({
    this.id,
    required this.name,
    required this.phone,
    this.country,
    this.countryCode,
    this.isFavorite = false,
    this.transactionCount = 0,
    this.lastTransaction,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'country': country,
      'country_code': countryCode,
      'is_favorite': isFavorite ? 1 : 0,
      'transaction_count': transactionCount,
      'last_transaction': lastTransaction?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Contact.fromMap(Map<String, dynamic> map) {
    return Contact(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      country: map['country'],
      countryCode: map['country_code'],
      isFavorite: map['is_favorite'] == 1,
      transactionCount: map['transaction_count'] ?? 0,
      lastTransaction: map['last_transaction'] != null
          ? DateTime.parse(map['last_transaction'])
          : null,
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Contact copyWith({
    String? id,
    String? name,
    String? phone,
    String? country,
    String? countryCode,
    bool? isFavorite,
    int? transactionCount,
    DateTime? lastTransaction,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      country: country ?? this.country,
      countryCode: countryCode ?? this.countryCode,
      isFavorite: isFavorite ?? this.isFavorite,
      transactionCount: transactionCount ?? this.transactionCount,
      lastTransaction: lastTransaction ?? this.lastTransaction,
      createdAt: createdAt,
    );
  }
}

/// Repository pour les contacts
class ContactRepository {
  static final ContactRepository _instance = ContactRepository._internal();
  factory ContactRepository() => _instance;
  ContactRepository._internal();

  Future<Database> get _db async => await AppDatabase.instance.database;

  /// Initialiser la table contacts
  static Future<void> createTable(Database db) async {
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
    await db.execute('CREATE INDEX IF NOT EXISTS idx_contacts_phone ON contacts(phone)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_contacts_favorite ON contacts(is_favorite)');
  }

  /// Ajouter ou mettre a jour un contact
  Future<Contact> upsert(Contact contact) async {
    final db = await _db;
    final id = contact.id ?? DateTime.now().millisecondsSinceEpoch.toString();

    final existing = await getByPhone(contact.phone);
    if (existing != null) {
      // Mettre a jour
      final updated = existing.copyWith(
        name: contact.name,
        country: contact.country,
        countryCode: contact.countryCode,
        transactionCount: existing.transactionCount + 1,
        lastTransaction: DateTime.now(),
      );
      await db.update(
        'contacts',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
      return updated;
    } else {
      // Inserer
      final newContact = Contact(
        id: id,
        name: contact.name,
        phone: contact.phone,
        country: contact.country,
        countryCode: contact.countryCode,
        transactionCount: 1,
        lastTransaction: DateTime.now(),
      );
      await db.insert('contacts', newContact.toMap());
      return newContact;
    }
  }

  /// Obtenir un contact par telephone
  Future<Contact?> getByPhone(String phone) async {
    final db = await _db;
    final result = await db.query(
      'contacts',
      where: 'phone = ?',
      whereArgs: [phone],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Contact.fromMap(result.first);
  }

  /// Obtenir tous les contacts
  Future<List<Contact>> getAll() async {
    final db = await _db;
    final result = await db.query(
      'contacts',
      orderBy: 'is_favorite DESC, transaction_count DESC, name ASC',
    );
    return result.map((e) => Contact.fromMap(e)).toList();
  }

  /// Obtenir les contacts favoris
  Future<List<Contact>> getFavorites() async {
    final db = await _db;
    final result = await db.query(
      'contacts',
      where: 'is_favorite = 1',
      orderBy: 'transaction_count DESC, name ASC',
    );
    return result.map((e) => Contact.fromMap(e)).toList();
  }

  /// Obtenir les contacts recents
  Future<List<Contact>> getRecent({int limit = 10}) async {
    final db = await _db;
    final result = await db.query(
      'contacts',
      orderBy: 'last_transaction DESC',
      limit: limit,
    );
    return result.map((e) => Contact.fromMap(e)).toList();
  }

  /// Rechercher des contacts
  Future<List<Contact>> search(String query) async {
    final db = await _db;
    final result = await db.query(
      'contacts',
      where: 'name LIKE ? OR phone LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'is_favorite DESC, name ASC',
    );
    return result.map((e) => Contact.fromMap(e)).toList();
  }

  /// Marquer comme favori
  Future<void> toggleFavorite(String id) async {
    final db = await _db;
    await db.rawUpdate(
      'UPDATE contacts SET is_favorite = CASE WHEN is_favorite = 1 THEN 0 ELSE 1 END WHERE id = ?',
      [id],
    );
  }

  /// Supprimer un contact
  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }
}
