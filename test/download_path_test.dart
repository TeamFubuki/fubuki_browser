import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/engine/cef/cef_web_engine_adapter.dart';
import 'package:fubuki_browser/src/engine/desktop/desktop_webview_window_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('chooseDownloadPath', () {
    test('throws in CEF adapter until implemented', () async {
      final adapter = CefWebEngineAdapter();

      expect(
        () => adapter.chooseDownloadPath('tab-1'),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('throws in desktop webview adapter until implemented', () async {
      final adapter = DesktopWebviewWindowAdapter();

      expect(
        () => adapter.chooseDownloadPath('tab-1'),
        throwsA(isA<UnimplementedError>()),
      );
    });
  });
}
