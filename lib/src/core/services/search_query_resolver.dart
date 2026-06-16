import 'dart:core';

import '../models/app_settings.dart';

class SearchQueryResolver {
  static bool looksLikeUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return false;
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed != null && parsed.hasScheme) {
      if (parsed.host.isNotEmpty) {
        return true;
      }
      if (parsed.scheme == 'file' && trimmed.startsWith('file://')) {
        return true;
      }
    }

    if (_looksLikeLocalHost(trimmed) || _looksLikeIpv4(trimmed)) {
      return true;
    }

    return !trimmed.contains(' ') && trimmed.contains('.');
  }

  static String resolve(String input, SearchEngine engine) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed != null &&
        parsed.hasScheme &&
        (parsed.host.isNotEmpty || parsed.scheme == 'file')) {
      return trimmed;
    }
    if (looksLikeUrl(trimmed)) {
      return 'https://$trimmed';
    }
    final query = Uri.encodeQueryComponent(trimmed);
    return engine.template.replaceFirst('%s', query);
  }

  static bool _looksLikeLocalHost(String input) {
    return input == 'localhost' ||
        input.startsWith('localhost:') ||
        input.startsWith('127.0.0.1:') ||
        input == '127.0.0.1';
  }

  static bool _looksLikeIpv4(String input) {
    final host = input.split('/').first.split(':').first;
    final parts = host.split('.');
    if (parts.length != 4) {
      return false;
    }
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) {
        return false;
      }
    }
    return true;
  }
}
