import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/services/search_query_resolver.dart';

void main() {
  group('SearchQueryResolver', () {
    test('returns full URL as-is', () {
      expect(
        SearchQueryResolver.resolve(
          'https://example.com',
          SearchEngine.google,
        ),
        'https://example.com',
      );
    });

    test('adds https scheme for host-like input', () {
      expect(
        SearchQueryResolver.resolve('example.com', SearchEngine.google),
        'https://example.com',
      );
    });

    test('detects URL-like input without a scheme', () {
      expect(SearchQueryResolver.looksLikeUrl('example.com/docs'), isTrue);
      expect(SearchQueryResolver.looksLikeUrl('localhost:3000'), isTrue);
      expect(SearchQueryResolver.looksLikeUrl('127.0.0.1:8080/app'), isTrue);
      expect(SearchQueryResolver.looksLikeUrl('file:///tmp/test.html'), isTrue);
      expect(SearchQueryResolver.looksLikeUrl('fubuki browser'), isFalse);
    });

    test('converts plain text into search URL', () {
      expect(
        SearchQueryResolver.resolve('fubuki browser', SearchEngine.duckDuckGo),
        'https://duckduckgo.com/?q=fubuki+browser',
      );
    });
  });
}
