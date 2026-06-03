import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/browser_controller.dart';
import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/bookmark.dart';
import 'package:fubuki_browser/src/core/models/history_entry.dart';
import 'package:fubuki_browser/src/engine/web_engine_adapter.dart';
import 'package:fubuki_browser/src/storage/bookmark_repository.dart';
import 'package:fubuki_browser/src/storage/history_repository.dart';
import 'package:fubuki_browser/src/storage/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BrowserController', () {
    test('notifies listeners when a load error event is received', () async {
      final adapter = _FakeWebEngineAdapter();
      final controller = BrowserController(
        bookmarkRepository: _FakeBookmarkRepository(),
        historyRepository: _FakeHistoryRepository(),
        settingsRepository: _FakeSettingsRepository(),
        engineAdapter: adapter,
      );

      var notificationCount = 0;
      controller.addListener(() {
        notificationCount++;
      });

      await controller.initialize();
      final tabId = controller.activeTabId!;
      final baselineCount = notificationCount;

      adapter.emit(
        tabId,
        const LoadErrorEvent(
          code: -1,
          errorText: 'Failed to load.',
          failedUrl: 'https://example.com',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(notificationCount, baselineCount + 1);
    });
  });
}

class _FakeBookmarkRepository implements BookmarkRepository {
  @override
  Future<List<Bookmark>> listAll() async => <Bookmark>[];

  @override
  Future<void> upsert(Bookmark bookmark) async {}
}

class _FakeHistoryRepository implements HistoryRepository {
  @override
  Future<void> insert(HistoryEntry entry) async {}

  @override
  Future<List<HistoryEntry>> listRecent({int limit = 50}) async =>
      <HistoryEntry>[];
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<AppSettings> load() async => AppSettings.defaults();

  @override
  Future<void> save(AppSettings settings) async {}
}

class _FakeWebEngineAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};

  void emit(String tabId, WebEngineEvent event) {
    _controllers[tabId]?.add(event);
  }

  @override
  Widget buildView(String tabId) => const SizedBox.shrink();

  @override
  Future<void> chooseDownloadPath(String tabId) async {}

  @override
  Future<void> closeTab(String tabId) async {
    await _controllers.remove(tabId)?.close();
  }

  @override
  Future<void> createTab(String tabId) async {
    _controllers[tabId] = StreamController<WebEngineEvent>.broadcast();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }

  @override
  Stream<WebEngineEvent> eventsFor(String tabId) {
    return _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    ).stream;
  }

  @override
  Future<void> goBack(String tabId) async {}

  @override
  Future<void> goForward(String tabId) async {}

  @override
  Future<void> loadUrl(String tabId, String url) async {}

  @override
  Future<void> openDevTools(String tabId) async {}

  @override
  Future<void> reload(String tabId) async {}

  @override
  Future<void> stop(String tabId) async {}
}
