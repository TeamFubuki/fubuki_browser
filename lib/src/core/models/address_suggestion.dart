import 'package:flutter/material.dart';

import 'bookmark.dart';
import 'history_entry.dart';

enum AddressSuggestionType {
  history,
  bookmark,
}

class AddressSuggestion {
  const AddressSuggestion({
    required this.title,
    required this.url,
    required this.type,
    this.faviconUrl,
  });

  final String title;
  final String url;
  final AddressSuggestionType type;
  final String? faviconUrl;

  factory AddressSuggestion.fromHistory(HistoryEntry entry) {
    return AddressSuggestion(
      title: entry.title,
      url: entry.url,
      type: AddressSuggestionType.history,
    );
  }

  factory AddressSuggestion.fromBookmark(Bookmark bookmark) {
    return AddressSuggestion(
      title: bookmark.title,
      url: bookmark.url,
      type: AddressSuggestionType.bookmark,
    );
  }

  IconData get icon => switch (type) {
        AddressSuggestionType.history => Icons.history_rounded,
        AddressSuggestionType.bookmark => Icons.bookmark_rounded,
      };
}
