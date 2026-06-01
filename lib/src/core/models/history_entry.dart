import 'package:uuid/uuid.dart';

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.url,
    required this.title,
    required this.accessedAt,
  });

  final String id;
  final String url;
  final String title;
  final DateTime accessedAt;

  factory HistoryEntry.create({required String url, required String title}) {
    return HistoryEntry(
      id: const Uuid().v4(),
      url: url,
      title: title.isEmpty ? url : title,
      accessedAt: DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'url': url,
      'title': title,
      'accessed_at': accessedAt.toIso8601String(),
    };
  }

  factory HistoryEntry.fromMap(Map<String, Object?> map) {
    return HistoryEntry(
      id: map['id'] as String,
      url: map['url'] as String,
      title: map['title'] as String,
      accessedAt: DateTime.parse(map['accessed_at'] as String),
    );
  }
}
