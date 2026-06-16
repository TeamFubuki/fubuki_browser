import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/services/library_search_filter.dart';

void main() {
  group('LibrarySearchFilter', () {
    test('matches bookmark and history entries by title or URL', () {
      expect(
        LibrarySearchFilter.matches(
          title: 'Fubuki Browser',
          url: 'https://example.com',
          query: 'fubuki',
        ),
        isTrue,
      );
      expect(
        LibrarySearchFilter.matches(
          title: 'Example',
          url: 'https://docs.fubuki.dev',
          query: 'fubuki',
        ),
        isTrue,
      );
      expect(
        LibrarySearchFilter.matches(
          title: 'Example',
          url: 'https://example.com',
          query: 'missing',
        ),
        isFalse,
      );
    });
  });
}
