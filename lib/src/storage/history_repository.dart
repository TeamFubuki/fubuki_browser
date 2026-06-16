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

  Future<List<HistoryEntry>> search(String query) async {
    final sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) {
      return listRecent();
    }
    final rows = await _database.database.rawQuery('''
      SELECT h.* FROM history_entries h
      JOIN history_entries_fts f ON h.rowid = f.rowid
      WHERE history_entries_fts MATCH ?
      ORDER BY h.accessed_at DESC
    ''', [sanitized]);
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

  String _sanitizeFtsQuery(String query) {
    return query
        .trim()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .map((term) => '"$term"*')
        .join(' ');
  }
}
