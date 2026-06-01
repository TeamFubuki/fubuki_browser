import 'dart:core';

import '../models/app_settings.dart';

class SearchQueryResolver {
  static String resolve(String input, SearchEngine engine) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
      return trimmed;
    }
    if (!trimmed.contains(' ') && trimmed.contains('.')) {
      return 'https://$trimmed';
    }
    final query = Uri.encodeQueryComponent(trimmed);
    return engine.template.replaceFirst('%s', query);
  }
}
