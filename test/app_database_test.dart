import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:fubuki_browser/src/storage/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('migrates version 5 settings to include command bar settings', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final tempDir = await Directory.systemTemp.createTemp('fubuki_db_test_');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final dbPath = p.join(tempDir.path, 'migration.db');

    final legacyDb = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: (db, version) async {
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
              shortcut_bindings TEXT NOT NULL DEFAULT '{}'
            )
          ''');
        },
      ),
    );
    await legacyDb.close();

    final migratedDb = await AppDatabase.openRaw(dbPath);
    addTearDown(() => migratedDb.close());

    final columns = await migratedDb.rawQuery('PRAGMA table_info(settings)');
    final columnNames = columns.map((row) => row['name'] as String).toSet();

    expect(columnNames, contains('download_directory_path'));
    expect(columnNames, contains('command_bar_section_visibility'));
    expect(columnNames, contains('command_bar_max_results'));
  });
}
