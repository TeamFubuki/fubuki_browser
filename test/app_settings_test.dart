import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/app_settings.dart';

void main() {
  group('AppSettings homepage resolution', () {
    test('uses Fubuki Start by default', () {
      final settings = AppSettings.defaults();

      expect(settings.usesFubukiStart, isTrue);
      expect(
        settings.resolvedHomepageUrl,
        SearchEngine.duckDuckGo.homeUrl,
      );
    });

    test('resolves custom homepage preset', () {
      final settings = AppSettings.defaults().copyWith(
        newTabContentMode: NewTabContentMode.webPage,
        homepagePreset: HomepagePreset.custom,
        homepage: 'https://example.com',
      );

      expect(settings.usesFubukiStart, isFalse);
      expect(settings.resolvedHomepageUrl, 'https://example.com');
    });
  });
}
