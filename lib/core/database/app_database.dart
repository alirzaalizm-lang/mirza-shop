import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../models/category.dart';

/// SQLite database (spec §2.2, chapter 3, chapter 18).
///
/// * Fully offline, single file inside `/MirzaShop/Database`.
/// * Indexes on name, barcode, product code (+ FTS5 trigram index) for
///   instant search with 100k+ products (§3.1, §10.10, §13.4).
/// * Versioned schema via `PRAGMA user_version` so updates never wipe data
///   (§13.11, §27.9).
class AppDatabase {
  final Database raw;

  /// Whether the FTS5 trigram index is available on this SQLite build.
  late final bool hasFts;

  static const int schemaVersion = 1;

  AppDatabase._(this.raw);

  /// Opens (creating/migrating if needed) the database at [path].
  factory AppDatabase.open(String path) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    final db = AppDatabase._(sqlite3.open(path));
    db._configure();
    db._migrate();
    return db;
  }

  /// In-memory database (tests, temporary restore validation).
  factory AppDatabase.memory() {
    final db = AppDatabase._(sqlite3.openInMemory());
    db._configure();
    db._migrate();
    return db;
  }

  void _configure() {
    raw.execute('PRAGMA foreign_keys = ON;');
    try {
      raw.execute('PRAGMA journal_mode = WAL;');
    } catch (_) {
      // in-memory databases do not support WAL – ignore.
    }
    raw.execute('PRAGMA synchronous = NORMAL;');
    raw.execute('PRAGMA temp_store = MEMORY;');
    raw.execute('PRAGMA cache_size = -16000;');
  }

  int get userVersion => raw.select('PRAGMA user_version;').first.columnAt(0) as int;

  void _migrate() {
    final current = userVersion;
    if (current < 1) {
      raw.execute('BEGIN;');
      try {
        _createV1();
        raw.execute('PRAGMA user_version = 1;');
        raw.execute('COMMIT;');
      } catch (e) {
        raw.execute('ROLLBACK;');
        rethrow;
      }
    }
    // Future migrations: if (current < 2) { ... ALTER TABLE ... }
    hasFts = _detectFts();
  }

  bool _detectFts() {
    final r = raw.select("SELECT name FROM sqlite_master WHERE type='table' AND name='products_fts'");
    return r.isNotEmpty;
  }

  void _createV1() {
    raw.execute('''
      CREATE TABLE IF NOT EXISTS categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        icon INTEGER NOT NULL DEFAULT 0,
        color INTEGER NOT NULL DEFAULT 4278249215,
        is_default INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      );
    ''');
    raw.execute('''
      CREATE TABLE IF NOT EXISTS products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        purchase_price INTEGER NOT NULL DEFAULT 0,
        barcode TEXT,
        product_code TEXT,
        category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
        description TEXT NOT NULL DEFAULT '',
        image_path TEXT,
        unit TEXT NOT NULL DEFAULT 'piece',
        stock REAL NOT NULL DEFAULT 0,
        min_stock REAL NOT NULL DEFAULT 0,
        supplier TEXT NOT NULL DEFAULT '',
        search_text TEXT NOT NULL DEFAULT '',
        view_count INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      );
    ''');
    raw.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode) WHERE barcode IS NOT NULL;');
    raw.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_products_code ON products(product_code) WHERE product_code IS NOT NULL;');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_name ON products(name);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_category ON products(category_id);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_created ON products(created_at);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_price ON products(price);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_deleted ON products(deleted_at);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_products_views ON products(view_count);');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS price_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        old_price INTEGER NOT NULL,
        new_price INTEGER NOT NULL,
        kind TEXT NOT NULL DEFAULT 'sale',
        changed_at INTEGER NOT NULL
      );
    ''');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_price_history_product ON price_history(product_id);');

    raw.execute('CREATE TABLE IF NOT EXISTS settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS backups(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        app_version TEXT NOT NULL,
        product_count INTEGER NOT NULL,
        kind TEXT NOT NULL DEFAULT 'manual',
        size_bytes INTEGER NOT NULL DEFAULT 0,
        encrypted INTEGER NOT NULL DEFAULT 0
      );
    ''');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS change_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER,
        product_name TEXT,
        operation TEXT NOT NULL,
        details TEXT,
        changed_at INTEGER NOT NULL
      );
    ''');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_change_log_time ON change_log(changed_at);');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        total INTEGER NOT NULL,
        item_count REAL NOT NULL,
        profit INTEGER NOT NULL DEFAULT 0
      );
    ''');
    raw.execute('''
      CREATE TABLE IF NOT EXISTS sale_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price INTEGER NOT NULL,
        purchase_price INTEGER NOT NULL DEFAULT 0,
        line_total INTEGER NOT NULL
      );
    ''');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_sales_created ON sales(created_at);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_sale_items_sale ON sale_items(sale_id);');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_sale_items_product ON sale_items(product_id);');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS purchases(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        total INTEGER NOT NULL,
        item_count REAL NOT NULL,
        supplier TEXT NOT NULL DEFAULT ''
      );
    ''');
    raw.execute('''
      CREATE TABLE IF NOT EXISTS purchase_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_cost INTEGER NOT NULL,
        line_total INTEGER NOT NULL
      );
    ''');
    raw.execute('CREATE INDEX IF NOT EXISTS idx_purchases_created ON purchases(created_at);');

    raw.execute('''
      CREATE TABLE IF NOT EXISTS logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        level TEXT NOT NULL,
        section TEXT NOT NULL,
        type TEXT NOT NULL,
        message TEXT NOT NULL,
        stack TEXT
      );
    ''');

    // Full text index (trigram => substring search for Persian & latin).
    try {
      raw.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS products_fts USING fts5(
          search_text, content='products', content_rowid='id', tokenize='trigram'
        );
      ''');
      raw.execute('''
        CREATE TRIGGER IF NOT EXISTS products_ai AFTER INSERT ON products BEGIN
          INSERT INTO products_fts(rowid, search_text) VALUES (new.id, new.search_text);
        END;
      ''');
      raw.execute('''
        CREATE TRIGGER IF NOT EXISTS products_ad AFTER DELETE ON products BEGIN
          INSERT INTO products_fts(products_fts, rowid, search_text) VALUES('delete', old.id, old.search_text);
        END;
      ''');
      raw.execute('''
        CREATE TRIGGER IF NOT EXISTS products_au AFTER UPDATE OF search_text ON products BEGIN
          INSERT INTO products_fts(products_fts, rowid, search_text) VALUES('delete', old.id, old.search_text);
          INSERT INTO products_fts(rowid, search_text) VALUES (new.id, new.search_text);
        END;
      ''');
    } catch (_) {
      // SQLite without FTS5/trigram: the repository falls back to LIKE search.
    }

    _seedCategories();
  }

  void _seedCategories() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final stmt = raw.prepare(
        'INSERT OR IGNORE INTO categories(name, icon, color, is_default, sort_order, created_at) VALUES (?, ?, ?, 1, ?, ?)');
    var order = 0;
    for (final c in DefaultCategories.all) {
      stmt.execute([c.$1, c.$3, c.$4, order++, now]);
    }
    stmt.dispose();
  }

  // ---------------------------------------------------------------------------
  // Small helpers
  // ---------------------------------------------------------------------------

  List<Map<String, Object?>> select(String sql, [List<Object?> params = const []]) {
    final rs = raw.select(sql, params);
    return rs.map((r) => Map<String, Object?>.from(r)).toList(growable: false);
  }

  Object? scalar(String sql, [List<Object?> params = const []]) {
    final rs = raw.select(sql, params);
    if (rs.isEmpty) return null;
    return rs.first.columnAt(0);
  }

  void execute(String sql, [List<Object?> params = const []]) => raw.execute(sql, params);

  int insert(String sql, [List<Object?> params = const []]) {
    raw.execute(sql, params);
    return raw.lastInsertRowId;
  }

  int get changes => raw.updatedRows;

  T transaction<T>(T Function() body) {
    raw.execute('BEGIN IMMEDIATE;');
    try {
      final result = body();
      raw.execute('COMMIT;');
      return result;
    } catch (_) {
      raw.execute('ROLLBACK;');
      rethrow;
    }
  }

  /// `PRAGMA quick_check` – spec §27.6 database health check.
  String healthCheck() {
    try {
      final r = raw.select('PRAGMA quick_check;');
      return r.isEmpty ? 'unknown' : (r.first.columnAt(0)?.toString() ?? 'unknown');
    } catch (e) {
      return e.toString();
    }
  }

  /// Rebuilds the FTS index from the products table.
  void rebuildSearchIndex() {
    if (!hasFts) return;
    raw.execute("INSERT INTO products_fts(products_fts) VALUES('rebuild');");
  }

  void checkpoint() {
    try {
      raw.execute('PRAGMA wal_checkpoint(TRUNCATE);');
    } catch (_) {}
  }

  void close() => raw.dispose();
}
