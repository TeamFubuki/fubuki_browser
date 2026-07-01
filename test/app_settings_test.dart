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
      expect(settings.commandBarMaxResults, 18);
      expect(
        CommandBarSection.values.every(settings.isCommandBarSectionEnabled),
        isTrue,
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

    test('clears download directory when null is passed explicitly', () {
      final settings = AppSettings.defaults().copyWith(
        downloadDirectoryPath: '/tmp/downloads',
      );

      final cleared = settings.copyWith(downloadDirectoryPath: null);

      expect(cleared.downloadDirectoryPath, isNull);
    });

    test('serializes command bar settings', () {
      final settings = AppSettings.defaults().copyWith(
        commandBarSectionVisibility: {
          ...AppSettings.defaults().commandBarSectionVisibility,
          CommandBarSection.history: false,
          CommandBarSection.bookmarks: false,
        },
        commandBarMaxResults: 24,
      );

      final restored = AppSettings.fromMap(settings.toMap());

      expect(restored.isCommandBarSectionEnabled(CommandBarSection.history),
          isFalse);
      expect(
        restored.isCommandBarSectionEnabled(CommandBarSection.bookmarks),
        isFalse,
      );
      expect(restored.commandBarMaxResults, 24);
    });

    test('restores default command bar sources when all are disabled', () {
      final settings = AppSettings.defaults().copyWith(
        commandBarSectionVisibility: {
          for (final section in CommandBarSection.values) section: false,
        },
      );

      expect(
        CommandBarSection.values.every(settings.isCommandBarSectionEnabled),
        isTrue,
      );
    });

    test('keeps at least one command bar source enabled when toggling', () {
      var settings = AppSettings.defaults();

      for (final section in CommandBarSection.values) {
        settings = settings.copyWithCommandBarSectionEnabled(section, false);
      }

      expect(settings.enabledCommandBarSections, [CommandBarSection.actions]);
    });
  });
}
