import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._(this.database);

  final Database database;

  static Future<AppDatabase> open() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final directory = await getApplicationSupportDirectory();
    final path = p.join(directory.path, 'fubuki_browser.db');
    final db = await openRaw(path);
    return AppDatabase._(db);
  }

  static Future<Database> openRaw(String path) {
    return databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE bookmarks (
              id TEXT PRIMARY KEY,
              url TEXT NOT NULL,
              title TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE history_entries (
              id TEXT PRIMARY KEY,
              url TEXT NOT NULL,
              title TEXT NOT NULL,
              accessed_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              search_engine TEXT NOT NULL,
              homepage TEXT NOT NULL,
              new_tab_content_mode TEXT NOT NULL DEFAULT 'fubukiStart',
              homepage_preset TEXT NOT NULL DEFAULT 'selectedSearchEngine',
              theme_mode TEXT NOT NULL,
              theme_style TEXT NOT NULL DEFAULT 'system',
              locale_code TEXT NOT NULL DEFAULT 'system',
              ui_font_family TEXT NOT NULL DEFAULT 'system',
              vertical_tabs INTEGER NOT NULL DEFAULT 0,
              download_directory_path TEXT,
              adblock_enabled INTEGER NOT NULL DEFAULT 0,
              shortcut_bindings TEXT NOT NULL DEFAULT '{}',
              command_bar_section_visibility TEXT NOT NULL DEFAULT '{}',
              command_bar_max_results INTEGER NOT NULL DEFAULT 18
            )
          ''');
          await _createFtsTables(db);
          await _createFtsTriggers(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              "ALTER TABLE settings ADD COLUMN theme_style TEXT NOT NULL DEFAULT 'system'",
            );
            await db.execute(
              "ALTER TABLE settings ADD COLUMN locale_code TEXT NOT NULL DEFAULT 'system'",
            );
            await db.execute(
              "ALTER TABLE settings ADD COLUMN ui_font_family TEXT NOT NULL DEFAULT 'system'",
            );
            await db.execute(
              'ALTER TABLE settings ADD COLUMN vertical_tabs INTEGER NOT NULL DEFAULT 0',
            );
            await db.execute(
              'ALTER TABLE settings ADD COLUMN adblock_enabled INTEGER NOT NULL DEFAULT 0',
            );
            await db.execute(
              "ALTER TABLE settings ADD COLUMN shortcut_bindings TEXT NOT NULL DEFAULT '{}'",
            );
          }
          if (oldVersion < 3) {
            await db.execute(
              "ALTER TABLE settings ADD COLUMN new_tab_content_mode TEXT NOT NULL DEFAULT 'fubukiStart'",
            );
            await db.execute(
              "ALTER TABLE settings ADD COLUMN homepage_preset TEXT NOT NULL DEFAULT 'selectedSearchEngine'",
            );
          }
          if (oldVersion < 4) {
            await db.execute(
              'ALTER TABLE settings ADD COLUMN download_directory_path TEXT',
            );
          }
          if (oldVersion < 5) {
            await _createFtsTables(db);
            await _createFtsTriggers(db);
            await _populateFtsTables(db);
          }
          if (oldVersion < 6) {
            await db.execute(
              "ALTER TABLE settings ADD COLUMN command_bar_section_visibility TEXT NOT NULL DEFAULT '{}'",
            );
            await db.execute(
              'ALTER TABLE settings ADD COLUMN command_bar_max_results INTEGER NOT NULL DEFAULT 18',
            );
          }
        },
      ),
    );
  }

  static Future<void> _createFtsTables(Database db) async {
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS bookmarks_fts USING fts5(
        title, url, content='bookmarks', content_rowid='rowid'
      )
    ''');
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS history_entries_fts USING fts5(
        title, url, content='history_entries', content_rowid='rowid'
      )
    ''');
  }

  static Future<void> _createFtsTriggers(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('bookmarks', 'history_entries')",
    );
    final tableNames = tables.map((t) => t['name'] as String).toSet();

    if (tableNames.contains('bookmarks')) {
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS bookmarks_ai AFTER INSERT ON bookmarks BEGIN
          INSERT INTO bookmarks_fts(rowid, title, url) VALUES (new.rowid, new.title, new.url);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS bookmarks_ad AFTER DELETE ON bookmarks BEGIN
          INSERT INTO bookmarks_fts(bookmarks_fts, rowid, title, url) VALUES ('delete', old.rowid, old.title, old.url);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS bookmarks_au AFTER UPDATE ON bookmarks BEGIN
          INSERT INTO bookmarks_fts(bookmarks_fts, rowid, title, url) VALUES ('delete', old.rowid, old.title, old.url);
          INSERT INTO bookmarks_fts(rowid, title, url) VALUES (new.rowid, new.title, new.url);
        END
      ''');
    }

    if (tableNames.contains('history_entries')) {
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS history_ai AFTER INSERT ON history_entries BEGIN
          INSERT INTO history_entries_fts(rowid, title, url) VALUES (new.rowid, new.title, new.url);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS history_ad AFTER DELETE ON history_entries BEGIN
          INSERT INTO history_entries_fts(history_entries_fts, rowid, title, url) VALUES ('delete', old.rowid, old.title, old.url);
        END
      ''');
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS history_au AFTER UPDATE ON history_entries BEGIN
          INSERT INTO history_entries_fts(history_entries_fts, rowid, title, url) VALUES ('delete', old.rowid, old.title, old.url);
          INSERT INTO history_entries_fts(rowid, title, url) VALUES (new.rowid, new.title, new.url);
        END
      ''');
    }
  }

  static Future<void> _populateFtsTables(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('bookmarks', 'history_entries')",
    );
    final tableNames = tables.map((t) => t['name'] as String).toSet();

    if (tableNames.contains('bookmarks')) {
      await db.execute(
          'INSERT INTO bookmarks_fts(rowid, title, url) SELECT rowid, title, url FROM bookmarks');
    }
    if (tableNames.contains('history_entries')) {
      await db.execute(
          'INSERT INTO history_entries_fts(rowid, title, url) SELECT rowid, title, url FROM history_entries');
    }
  }
}
