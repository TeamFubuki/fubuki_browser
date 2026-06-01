import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/models/app_settings.dart';
import 'app_database.dart';

class SettingsRepository {
  const SettingsRepository(this._database);

  final AppDatabase _database;

  Future<AppSettings> load() async {
    final rows = await _database.database.query(
      'settings',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (rows.isEmpty) {
      final defaults = AppSettings.defaults();
      await save(defaults);
      return defaults;
    }
    return AppSettings.fromMap(rows.first);
  }

  Future<void> save(AppSettings settings) async {
    final payload = <String, Object?>{
      'id': 1,
      ...settings.toMap(),
    };
    await _database.database.insert(
      'settings',
      payload,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
