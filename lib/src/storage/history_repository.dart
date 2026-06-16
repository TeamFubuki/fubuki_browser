import '../core/models/history_entry.dart';
import 'app_database.dart';

class HistoryRepository {
  const HistoryRepository(this._database);

  final AppDatabase _database;

  Future<void> insert(HistoryEntry entry) async {
    await _database.database.insert('history_entries', entry.toMap());
  }

  Future<List<HistoryEntry>> listRecent({int limit = 50}) async {
    final rows = await _database.database.query(
      'history_entries',
      orderBy: 'accessed_at DESC',
      limit: limit,
    );
    return rows.map(HistoryEntry.fromMap).toList();
  }

  Future<void> clear() async {
    await _database.database.delete('history_entries');
  }

  Future<void> delete(String id) async {
    await _database.database.delete(
      'history_entries',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
