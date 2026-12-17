import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/food_item.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    final file = p.join(root, 'foodledger.db');
    _database = await openDatabase(
      file,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE food_items (
            local_id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_email TEXT NOT NULL,
            remote_id INTEGER,
            client_id TEXT NOT NULL,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            description TEXT,
            price TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            calories INTEGER,
            unit TEXT,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            server_version INTEGER NOT NULL DEFAULT 1,
            local_version INTEGER NOT NULL DEFAULT 1,
            base_version INTEGER,
            is_dirty INTEGER NOT NULL DEFAULT 0,
            sync_state TEXT NOT NULL DEFAULT 'synced',
            created_at TEXT,
            updated_at TEXT,
            UNIQUE(owner_email, client_id)
          )
        ''');
        await db.execute('CREATE INDEX idx_food_owner_updated ON food_items(owner_email, updated_at)');
        await db.execute('CREATE INDEX idx_food_owner_pending ON food_items(owner_email, is_dirty)');
        await db.execute('''
          CREATE TABLE app_meta (
            meta_key TEXT PRIMARY KEY,
            meta_value TEXT
          )
        ''');
      },
    );
    return _database!;
  }

  Future<List<FoodItem>> getItems(String ownerEmail, {bool favoritesOnly = false}) async {
    final db = await database;
    final rows = await db.query(
      'food_items',
      where: favoritesOnly
          ? 'owner_email = ? AND is_deleted = 0 AND is_favorite = 1'
          : 'owner_email = ? AND is_deleted = 0',
      whereArgs: [ownerEmail],
      orderBy: 'updated_at DESC, local_id DESC',
    );
    return rows.map(FoodItem.fromDatabase).toList();
  }

  Future<List<FoodItem>> getPending(String ownerEmail) async {
    final db = await database;
    final rows = await db.query(
      'food_items',
      where: 'owner_email = ? AND is_dirty = 1',
      whereArgs: [ownerEmail],
      orderBy: 'local_id ASC',
    );
    return rows.map(FoodItem.fromDatabase).toList();
  }

  Future<List<FoodItem>> getConflicts(String ownerEmail) async {
    final db = await database;
    final rows = await db.query(
      'food_items',
      where: 'owner_email = ? AND sync_state = ?',
      whereArgs: [ownerEmail, 'conflict'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(FoodItem.fromDatabase).toList();
  }

  Future<FoodItem?> getByClientId(String ownerEmail, String clientId) async {
    final db = await database;
    final rows = await db.query(
      'food_items',
      where: 'owner_email = ? AND client_id = ?',
      whereArgs: [ownerEmail, clientId],
      limit: 1,
    );
    return rows.isEmpty ? null : FoodItem.fromDatabase(rows.first);
  }

  Future<void> saveItem(String ownerEmail, FoodItem item) async {
    final db = await database;
    final existing = await getByClientId(ownerEmail, item.clientId);
    final values = item.toDatabase(ownerEmail);
    if (existing?.localId != null) {
      await db.update(
        'food_items',
        values,
        where: 'local_id = ?',
        whereArgs: [existing!.localId],
      );
    } else {
      await db.insert('food_items', values, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> deleteLocal(String ownerEmail, String clientId) async {
    final db = await database;
    await db.delete(
      'food_items',
      where: 'owner_email = ? AND client_id = ?',
      whereArgs: [ownerEmail, clientId],
    );
  }

  Future<String?> readMeta(String key) async {
    final db = await database;
    final rows = await db.query('app_meta', where: 'meta_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['meta_value']?.toString();
  }

  Future<void> writeMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_meta',
      {'meta_key': key, 'meta_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMeta(String key) async {
    final db = await database;
    await db.delete('app_meta', where: 'meta_key = ?', whereArgs: [key]);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
