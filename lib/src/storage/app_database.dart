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
    final db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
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
              adblock_enabled INTEGER NOT NULL DEFAULT 0,
              shortcut_bindings TEXT NOT NULL DEFAULT '{}'
            )
          ''');
          await db.execute('''
            CREATE TABLE origin_permissions (
              origin TEXT NOT NULL,
              permission TEXT NOT NULL,
              decision TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              PRIMARY KEY (origin, permission)
            )
          ''');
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
            await db.execute('''
              CREATE TABLE origin_permissions (
                origin TEXT NOT NULL,
                permission TEXT NOT NULL,
                decision TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                PRIMARY KEY (origin, permission)
              )
            ''');
          }
        },
      ),
    );
    return AppDatabase._(db);
  }
}
