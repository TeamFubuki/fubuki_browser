import 'package:flutter_test/flutter_test.dart';
import 'package:fubuki_browser/src/engine/desktop/desktop_webview_window_adapter.dart';

void main() {
  group('isAllowedDesktopWebviewNavigationUrl', () {
    test('allows web page URLs', () {
      expect(
        isAllowedDesktopWebviewNavigationUrl('https://example.com'),
        isTrue,
      );
      expect(
        isAllowedDesktopWebviewNavigationUrl('HTTP://example.com/path'),
        isTrue,
      );
    });

    test('allows about blank pages created by the webview', () {
      expect(isAllowedDesktopWebviewNavigationUrl('about:blank'), isTrue);
    });

    test('blocks non-web schemes', () {
      expect(
        isAllowedDesktopWebviewNavigationUrl('file:///etc/passwd'),
        isFalse,
      );
      expect(
        isAllowedDesktopWebviewNavigationUrl('fubuki-poc://open/settings'),
        isFalse,
      );
      expect(
        isAllowedDesktopWebviewNavigationUrl('javascript:alert(1)'),
        isFalse,
      );
    });

    test('blocks malformed or hostless web URLs', () {
      expect(isAllowedDesktopWebviewNavigationUrl('not a url'), isFalse);
      expect(
        isAllowedDesktopWebviewNavigationUrl('https:///missing-host'),
        isFalse,
      );
    });
  });
}
