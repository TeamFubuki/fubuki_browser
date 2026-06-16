import '../core/models/bookmark.dart';
import 'app_database.dart';

class BookmarkRepository {
  const BookmarkRepository(this._database);

  final AppDatabase _database;

  Future<List<Bookmark>> listAll() async {
    final rows = await _database.database.query(
      'bookmarks',
      orderBy: 'created_at DESC',
    );
    return rows.map(Bookmark.fromMap).toList();
  }

  Future<List<Bookmark>> search(String query) async {
    final sanitized = _sanitizeFtsQuery(query);
    if (sanitized.isEmpty) {
      return listAll();
    }
    final rows = await _database.database.rawQuery('''
      SELECT b.* FROM bookmarks b
      JOIN bookmarks_fts f ON b.rowid = f.rowid
      WHERE bookmarks_fts MATCH ?
      ORDER BY b.created_at DESC
    ''', [sanitized]);
    return rows.map(Bookmark.fromMap).toList();
  }

  Future<void> save(Bookmark bookmark) async {
    await _database.database.transaction((txn) async {
      await txn.delete(
        'bookmarks',
        where: 'url = ?',
        whereArgs: [bookmark.url],
      );
      await txn.insert(
        'bookmarks',
        bookmark.toMap(),
      );
    });
  }

  Future<void> deleteByUrl(String url) async {
    await _database.database.delete(
      'bookmarks',
      where: 'url = ?',
      whereArgs: [url],
    );
  }

  Future<void> delete(String id) async {
    await _database.database.delete(
      'bookmarks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateTitle(String id, String title) async {
    await _database.database.update(
      'bookmarks',
      {'title': title},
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
