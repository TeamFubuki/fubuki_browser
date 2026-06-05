import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/services/adblock_filter_service.dart';

void main() {
  group('AdblockFilterRule', () {
    test('matches anchored host rules', () {
      final rule = AdblockFilterRule.parse('||doubleclick.net^');

      expect(rule.matches('https://doubleclick.net/page'), isTrue);
      expect(rule.matches('https://ads.doubleclick.net/script.js'), isTrue);
      expect(rule.matches('https://example.com/doubleclick.net'), isFalse);
    });

    test('matches wildcard url rules', () {
      final rule = AdblockFilterRule.parse('*/ads/*');

      expect(rule.matches('https://example.com/static/ads/banner.js'), isTrue);
      expect(rule.matches('https://example.com/static/content/banner.js'),
          isFalse);
    });
  });
}
