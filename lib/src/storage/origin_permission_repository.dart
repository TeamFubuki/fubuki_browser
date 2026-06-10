import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/models/origin_permission_decision.dart';
import 'app_database.dart';

class OriginPermissionRepository {
  const OriginPermissionRepository(this._database);

  final AppDatabase _database;

  Future<List<OriginPermissionDecision>> listAll() async {
    final rows = await _database.database.query(
      'origin_permissions',
      orderBy: 'updated_at DESC',
    );
    return rows
        .map((row) => OriginPermissionDecision.fromMap(row))
        .toList(growable: false);
  }

  Future<PermissionDecision?> getPermissionDecision(
    String origin,
    BrowserPermission permission,
  ) async {
    final rows = await _database.database.query(
      'origin_permissions',
      columns: ['decision'],
      where: 'origin = ? AND permission = ?',
      whereArgs: [origin, permission.storageKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return PermissionDecision.fromStorageKey(rows.first['decision'] as String?);
  }

  Future<void> setPermissionDecision(
    String origin,
    BrowserPermission permission,
    PermissionDecision decision,
  ) async {
    await _database.database.insert(
      'origin_permissions',
      OriginPermissionDecision(
        origin: origin,
        permission: permission,
        decision: decision,
        updatedAt: DateTime.now().toUtc(),
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearPermissionDecision(
    String origin,
    BrowserPermission permission,
  ) async {
    await _database.database.delete(
      'origin_permissions',
      where: 'origin = ? AND permission = ?',
      whereArgs: [origin, permission.storageKey],
    );
  }
}
