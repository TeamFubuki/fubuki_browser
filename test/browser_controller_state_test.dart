import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:fubuki_browser/src/core/browser_controller.dart';
import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/browser_download.dart';
import 'package:fubuki_browser/src/engine/web_engine_adapter.dart';
import 'package:fubuki_browser/src/storage/app_database.dart';
import 'package:fubuki_browser/src/storage/bookmark_repository.dart';
import 'package:fubuki_browser/src/storage/history_repository.dart';
import 'package:fubuki_browser/src/storage/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BrowserController state events', () {
    test('reflects navigation state events on the active tab', () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.openNewTab(makeActive: true);
      final tabId = harness.controller.activeTabId!;

      harness.engine.emit(
        tabId,
        const NavigationStateChangedEvent(
          canGoBack: true,
          canGoForward: false,
          url: 'https://example.com',
          isLoading: true,
          progress: 0.4,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final tab = harness.controller.activeTab!;
      expect(tab.canGoBack, isTrue);
      expect(tab.canGoForward, isFalse);
      expect(tab.url, 'https://example.com');
      expect(tab.isLoading, isTrue);
      expect(tab.progress, 0.4);
    });

    test('stores load errors and clears them after a new URL arrives',
        () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.openNewTab(makeActive: true);
      final tabId = harness.controller.activeTabId!;
      await harness.controller.loadInTab(tabId, 'https://failed.example');

      harness.engine.emit(
        tabId,
        const LoadErrorEvent(
          code: -7,
          errorText: 'Host not found',
          failedUrl: 'https://failed.example',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(harness.controller.activeTab!.errorText, 'Host not found');
      expect(harness.controller.activeTab!.failedUrl, 'https://failed.example');
      expect(harness.controller.activeTab!.errorCode, -7);

      harness.engine.emit(
        tabId,
        const PageMetadataChangedEvent(url: 'https://ok.example'),
      );
      await Future<void>.delayed(Duration.zero);

      expect(harness.controller.activeTab!.errorText, isNull);
      expect(harness.controller.activeTab!.failedUrl, isNull);
      expect(harness.controller.activeTab!.errorCode, isNull);
    });

    test('resets settings to defaults', () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.initialize();
      await harness.controller.updateSettings(
        AppSettings.defaults().copyWith(
          searchEngine: SearchEngine.google,
          themeStyle: AppThemeStyle.dark,
          useVerticalTabs: true,
        ),
      );

      await harness.controller.resetSettings();

      final settings = harness.controller.settings!;
      expect(settings.searchEngine, AppSettings.defaults().searchEngine);
      expect(settings.themeStyle, AppSettings.defaults().themeStyle);
      expect(settings.useVerticalTabs, isFalse);
    });

    test('stores download progress for the active tab', () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.openNewTab(makeActive: true);
      final tabId = harness.controller.activeTabId!;

      harness.engine.emit(
        tabId,
        const DownloadStateChangedEvent(
          downloadId: 1,
          fileName: 'movie.mp4',
          status: BrowserDownloadStatus.inProgress,
          progress: 0.25,
          receivedBytes: 250,
          totalBytes: 1000,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final download = harness.controller.activeDownload;
      expect(download, isNotNull);
      expect(download!.fileName, 'movie.mp4');
      expect(download.status, BrowserDownloadStatus.inProgress);
      expect(download.progress, 0.25);
      expect(download.receivedBytes, 250);
      expect(download.totalBytes, 1000);
    });

    test('preserves navigation state when an engine omits history flags',
        () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.openNewTab(makeActive: true);
      final tabId = harness.controller.activeTabId!;

      harness.engine.emit(
        tabId,
        const NavigationStateChangedEvent(
          canGoBack: true,
          canGoForward: false,
          url: 'https://example.com/one',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      harness.engine.emit(
        tabId,
        const NavigationStateChangedEvent(
          url: 'https://example.com/two',
          isLoading: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final tab = harness.controller.activeTab!;
      expect(tab.canGoBack, isTrue);
      expect(tab.canGoForward, isFalse);
      expect(tab.url, 'https://example.com/two');
    });

    test('removes downloads for a tab when the tab closes', () async {
      final harness = await _ControllerHarness.create();
      addTearDown(harness.dispose);

      await harness.controller.openNewTab(makeActive: true);
      await harness.controller.openNewTab(makeActive: true);
      final closingTabId = harness.controller.activeTabId!;

      harness.engine.emit(
        closingTabId,
        const DownloadStateChangedEvent(
          downloadId: 7,
          fileName: 'archive.zip',
          status: BrowserDownloadStatus.completed,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(harness.controller.activeDownload, isNotNull);

      await harness.controller.closeTab(closingTabId);

      expect(harness.controller.activeDownloads, isEmpty);
      expect(harness.controller.activeDownload, isNull);
    });
  });
}

class _ControllerHarness {
  _ControllerHarness({
    required this.controller,
    required this.engine,
    required this.database,
    required this.tempDir,
    required this.previousPathProvider,
  });

  final BrowserController controller;
  final _FakeWebEngineAdapter engine;
  final AppDatabase database;
  final Directory tempDir;
  final PathProviderPlatform previousPathProvider;

  static Future<_ControllerHarness> create() async {
    final previousPathProvider = PathProviderPlatform.instance;
    final tempDir = await Directory.systemTemp.createTemp(
      'fubuki_browser_test_',
    );
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
    final database = await AppDatabase.open();
    final engine = _FakeWebEngineAdapter();
    final controller = BrowserController(
      bookmarkRepository: BookmarkRepository(database),
      historyRepository: HistoryRepository(database),
      settingsRepository: SettingsRepository(database),
      engineAdapter: engine,
    );
    return _ControllerHarness(
      controller: controller,
      engine: engine,
      database: database,
      tempDir: tempDir,
      previousPathProvider: previousPathProvider,
    );
  }

  Future<void> dispose() async {
    controller.dispose();
    await database.database.close();
    PathProviderPlatform.instance = previousPathProvider;
    tempDir.deleteSync(recursive: true);
  }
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
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async =>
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
  WebEngineCapabilities get capabilities => const WebEngineCapabilities(
        supportsCustomDownloadDirectory: true,
        supportsRevealDownloadInFolder: true,
        supportsDownloadEvents: true,
      );

  @override
  String get runtimeName => 'Test Engine';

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
  Future<String?> pickDownloadDirectory() async => null;

  @override
  Future<void> goBack(String tabId) async {}

  @override
  Future<void> goForward(String tabId) async {}

  @override
  Future<void> loadUrl(String tabId, String url) async {}

  @override
  Future<void> revealDownloadInFolder(String path) async {}

  @override
  Future<void> openDevTools(String tabId) async {}

  @override
  Future<void> reload(String tabId) async {}

  @override
  Future<void> stop(String tabId) async {}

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
