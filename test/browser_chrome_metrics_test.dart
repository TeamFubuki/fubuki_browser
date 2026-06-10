import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/ui/screens/browser_screen.dart';

void main() {
  group('BrowserChromeMetrics', () {
    test('reserves macOS title bar and traffic light space', () {
      expect(
        BrowserChromeMetrics.headerTopInset(isMacOS: true),
        BrowserChromeMetrics.macOsTitleBarTopInset,
      );
      expect(
        BrowserChromeMetrics.leadingInset(isMacOS: true),
        BrowserChromeMetrics.macOsTrafficLightsInset,
      );
      expect(
        BrowserChromeMetrics.surfaceTopInset(isMacOS: true),
        BrowserChromeMetrics.macOsSurfaceTopInset,
      );
      expect(
        BrowserChromeMetrics.toolbarLeadingGap(isMacOS: true),
        BrowserChromeMetrics.macOsToolbarLeadingGap,
      );
    });

    test('keeps default desktop spacing on non-macOS', () {
      expect(
        BrowserChromeMetrics.headerTopInset(isMacOS: false),
        BrowserChromeMetrics.defaultHeaderTopInset,
      );
      expect(BrowserChromeMetrics.leadingInset(isMacOS: false), 0.0);
      expect(
        BrowserChromeMetrics.surfaceTopInset(isMacOS: false),
        BrowserChromeMetrics.defaultSurfaceTopInset,
      );
    });
  });
}
