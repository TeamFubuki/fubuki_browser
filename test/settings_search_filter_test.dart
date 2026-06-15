import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/services/settings_search_filter.dart';

void main() {
  group('SettingsSearchFilter', () {
    test('matches settings by name and description fields', () {
      expect(
        SettingsSearchFilter.matches(
          query: 'theme',
          fields: ['Appearance', 'Theme and language'],
        ),
        isTrue,
      );
      expect(
        SettingsSearchFilter.matches(
          query: 'privacy',
          fields: ['Downloads', 'Save files'],
        ),
        isFalse,
      );
    });
  });
}
