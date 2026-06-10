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

  test('closing one of two tabs switches active tab before engine shutdown',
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

    final engine = _BlockingWebEngineAdapter();
    final controller = BrowserController(
      bookmarkRepository: BookmarkRepository(database),
      historyRepository: HistoryRepository(database),
      originPermissionRepository: OriginPermissionRepository(database),
      settingsRepository: SettingsRepository(database),
      engineAdapter: engine,
    );
    addTearDown(controller.dispose);

    await controller.openNewTab(makeActive: true);
    final firstTabId = controller.activeTabId!;
    await controller.openNewTab(makeActive: true);
    final secondTabId = controller.activeTabId!;

    final closeFuture = controller.closeTab(secondTabId);
    await engine.closeStarted.future;

    expect(controller.tabs, hasLength(1));
    expect(controller.activeTabId, firstTabId);
    expect(engine.closeCalls, 1);

    engine.allowClose.complete();
    await closeFuture;

    expect(controller.tabs, hasLength(1));
    expect(controller.activeTabId, firstTabId);
  });

  test('closing a tab notifies listeners before engine shutdown completes',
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

    final engine = _BlockingWebEngineAdapter();
    final controller = BrowserController(
      bookmarkRepository: BookmarkRepository(database),
      historyRepository: HistoryRepository(database),
      originPermissionRepository: OriginPermissionRepository(database),
      settingsRepository: SettingsRepository(database),
      engineAdapter: engine,
    );
    addTearDown(controller.dispose);

    await controller.openNewTab(makeActive: true);
    await controller.openNewTab(makeActive: true);
    final tabId = controller.activeTabId!;

    var notifyCount = 0;
    controller.addListener(() {
      notifyCount += 1;
    });

    final closeFuture = controller.closeTab(tabId);
    await engine.closeStarted.future;

    expect(notifyCount, greaterThan(0));

    engine.allowClose.complete();
    await closeFuture;
  });

  test('closing the same tab twice only invokes engine close once', () async {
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

    final engine = _BlockingWebEngineAdapter();
    final controller = BrowserController(
      bookmarkRepository: BookmarkRepository(database),
      historyRepository: HistoryRepository(database),
      originPermissionRepository: OriginPermissionRepository(database),
      settingsRepository: SettingsRepository(database),
      engineAdapter: engine,
    );
    addTearDown(controller.dispose);

    await controller.openNewTab(makeActive: true);
    await controller.openNewTab(makeActive: true);
    final tabId = controller.activeTabId!;

    final firstClose = controller.closeTab(tabId);
    await engine.closeStarted.future;
    final secondClose = controller.closeTab(tabId);

    expect(engine.closeCalls, 1);

    engine.allowClose.complete();
    await firstClose;
    await secondClose;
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

class _BlockingWebEngineAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};
  final Completer<void> closeStarted = Completer<void>();
  final Completer<void> allowClose = Completer<void>();
  int closeCalls = 0;

  @override
  Future<void> createTab(String tabId) async {
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
  }

  @override
  Future<void> closeTab(String tabId) async {
    closeCalls += 1;
    if (!closeStarted.isCompleted) {
      closeStarted.complete();
    }
    await allowClose.future;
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
  Future<void> chooseDownloadPath(String tabId) async {}

  @override
  Future<void> dismissPermissionPrompt(String tabId, int promptId) async {}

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
