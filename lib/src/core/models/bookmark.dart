import 'package:uuid/uuid.dart';

class Bookmark {
  const Bookmark({
    required this.id,
    required this.url,
    required this.title,
    required this.createdAt,
  });

  final String id;
  final String url;
  final String title;
  final DateTime createdAt;

  factory Bookmark.create({required String url, required String title}) {
    return Bookmark(
      id: const Uuid().v4(),
      url: url,
      title: title.isEmpty ? url : title,
      createdAt: DateTime.now(),
    );
  }

  Bookmark copyWith({String? title, String? url}) {
    return Bookmark(
      id: id,
      url: url ?? this.url,
      title: title ?? this.title,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'url': url,
      'title': title,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Bookmark.fromMap(Map<String, Object?> map) {
    return Bookmark(
      id: map['id'] as String,
      url: map['url'] as String,
      title: map['title'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
