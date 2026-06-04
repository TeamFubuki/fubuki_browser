import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

  Future<void> upsert(Bookmark bookmark) async {
    await _database.database.insert(
      'bookmarks',
      bookmark.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteByUrl(String url) async {
    await _database.database.delete(
      'bookmarks',
      where: 'url = ?',
      whereArgs: [url],
    );
  }
}
