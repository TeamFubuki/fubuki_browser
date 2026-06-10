import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:fubuki_browser/src/core/browser_controller.dart';
import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/origin_permission_decision.dart';
import 'package:fubuki_browser/src/engine/web_engine_adapter.dart';
import 'package:fubuki_browser/src/storage/app_database.dart';
import 'package:fubuki_browser/src/storage/bookmark_repository.dart';
import 'package:fubuki_browser/src/storage/history_repository.dart';
import 'package:fubuki_browser/src/storage/origin_permission_repository.dart';
import 'package:fubuki_browser/src/storage/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BrowserController favicon handling', () {
    test('clears favicon when loading a new URL and when URL changes',
        () async {
      final previousPathProvider = PathProviderPlatform.instance;
      final tempDir = await Directory.systemTemp.createTemp(
        'fubuki_browser_test_',
      );
      PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
      addTearDown(() {
        PathProviderPlatform.instance = previousPathProvider;
        tempDir.deleteSync(recursive: true);
      });

      final database = await AppDatabase.open();
      addTearDown(() async {
        await database.database.close();
      });

      final engine = _FakeWebEngineAdapter();
      final controller = BrowserController(
        bookmarkRepository: BookmarkRepository(database),
        historyRepository: HistoryRepository(database),
        originPermissionRepository: OriginPermissionRepository(database),
        settingsRepository: SettingsRepository(database),
        engineAdapter: engine,
      );
      addTearDown(controller.dispose);

      await controller.openNewTab(makeActive: true);
      final tabId = controller.activeTabId!;

      engine.emit(
        tabId,
        const PageMetadataChangedEvent(
          title: 'Example One',
          url: 'https://one.example',
        ),
      );
      engine.emit(
        tabId,
        const PageMetadataChangedEvent(
          faviconUrl: 'https://one.example/favicon.ico',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        controller.activeTab!.faviconUrl,
        'https://one.example/favicon.ico',
      );

      await controller.loadInTab(tabId, 'https://two.example');
      await Future<void>.delayed(Duration.zero);
      expect(controller.activeTab!.url, 'https://two.example');
      expect(controller.activeTab!.faviconUrl, '');

      engine.emit(
        tabId,
        const PageMetadataChangedEvent(
          title: 'Example Two',
          url: 'https://two.example',
        ),
      );
      engine.emit(
        tabId,
        const PageMetadataChangedEvent(
          faviconUrl: 'https://two.example/favicon.ico',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
          controller.activeTab!.faviconUrl, 'https://two.example/favicon.ico');

      engine.emit(
        tabId,
        const PageMetadataChangedEvent(
          url: 'https://three.example',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.activeTab!.faviconUrl, '');
    });

    test('opens popup requests in a new active tab', () async {
      final previousPathProvider = PathProviderPlatform.instance;
      final tempDir = await Directory.systemTemp.createTemp(
        'fubuki_browser_test_',
      );
      PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
      addTearDown(() {
        PathProviderPlatform.instance = previousPathProvider;
        tempDir.deleteSync(recursive: true);
      });

      final database = await AppDatabase.open();
      addTearDown(() async {
        await database.database.close();
      });

      final engine = _FakeWebEngineAdapter();
      final controller = BrowserController(
        bookmarkRepository: BookmarkRepository(database),
        historyRepository: HistoryRepository(database),
        originPermissionRepository: OriginPermissionRepository(database),
        settingsRepository: SettingsRepository(database),
        engineAdapter: engine,
      );
      addTearDown(controller.dispose);

      await controller.openNewTab(makeActive: true);
      final sourceTabId = controller.activeTabId!;

      engine.emit(
        sourceTabId,
        const PopupRequestedEvent(targetUrl: 'https://popup.example'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.tabs, hasLength(2));
      expect(controller.activeTab?.url, 'https://popup.example');
      expect(controller.activeTab?.showNewTabPage, isFalse);
    });
  });
}

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this._root);

  final String _root;

  String _path(String name) {
    final path = '$_root/$name';
    Directory(path).createSync(recursive: true);
    return path;
  }

  @override
  Future<String?> getApplicationCachePath() async => _path('cache');

  @override
  Future<String?> getApplicationDocumentsPath() async => _path('documents');

  @override
  Future<String?> getApplicationSupportPath() async => _path('support');

  @override
  Future<List<String>?> getExternalCachePaths() async => null;

  @override
  Future<List<String>?> getExternalStoragePaths(
          {StorageDirectory? type}) async =>
      null;

  @override
  Future<String?> getExternalStoragePath() async => null;

  @override
  Future<String?> getDownloadsPath() async => '$_root/downloads';

  @override
  Future<String?> getLibraryPath() async => _path('library');

  @override
  Future<String?> getTemporaryPath() async => _path('tmp');
}

class _FakeWebEngineAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};

  @override
  Future<void> createTab(String tabId) async {
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
  }

  void emit(String tabId, WebEngineEvent event) {
    _controllers[tabId]?.add(event);
  }

  @override
  Future<void> closeTab(String tabId) async {
    await _controllers.remove(tabId)?.close();
  }

  @override
  Widget buildView(String tabId) => const SizedBox.shrink();

  @override
  Stream<WebEngineEvent> eventsFor(String tabId) {
    return _controllers
        .putIfAbsent(
          tabId,
          () => StreamController<WebEngineEvent>.broadcast(),
        )
        .stream;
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
  Future<void> respondToPermissionPrompt(
    String tabId,
    int promptId,
    bool allow,
  ) async {}

  @override
  Future<void> reload(String tabId) async {}

  @override
  Future<void> stop(String tabId) async {}

  @override
  Future<void> chooseDownloadPath(String tabId) async {}

  @override
  Future<void> dismissPermissionPrompt(String tabId, int promptId) async {}

  @override
  Future<void> syncPermissionDecisions(
    List<OriginPermissionDecision> decisions,
  ) async {}

  @override
  void updateSettings(AppSettings settings) {}

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }
}
