import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:fubuki_browser/src/core/browser_controller.dart';
import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/engine/web_engine_adapter.dart';
import 'package:fubuki_browser/src/storage/app_database.dart';
import 'package:fubuki_browser/src/storage/bookmark_repository.dart';
import 'package:fubuki_browser/src/storage/history_repository.dart';
import 'package:fubuki_browser/src/storage/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bookmark save replaces by URL and delete removes the record', () async {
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

    final bookmarkRepository = BookmarkRepository(database);
    final controller = BrowserController(
      bookmarkRepository: bookmarkRepository,
      historyRepository: HistoryRepository(database),
      settingsRepository: SettingsRepository(database),
      engineAdapter: _FakeWebEngineAdapter(),
    );
    addTearDown(controller.dispose);

    await controller.openNewTab(makeActive: true);
    final tabId = controller.activeTabId!;
    await controller.loadInTab(tabId, 'https://example.com');
    await controller.saveBookmark();
    await controller.saveBookmark();

    expect(controller.isActiveTabBookmarked, isTrue);
    expect(controller.bookmarks, hasLength(1));
    expect(await bookmarkRepository.listAll(), hasLength(1));

    await controller.removeBookmarkByUrl('https://example.com');

    expect(controller.isActiveTabBookmarked, isFalse);
    expect(controller.bookmarks, isEmpty);
    expect(await bookmarkRepository.listAll(), isEmpty);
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
  @override
  WebEngineCapabilities get capabilities => const WebEngineCapabilities();

  @override
  String get runtimeName => 'Test Engine';

  @override
  Future<void> createTab(String tabId) async {}

  @override
  Future<void> closeTab(String tabId) async {}

  @override
  Widget buildView(String tabId) => const SizedBox.shrink();

  @override
  Future<String?> pickDownloadDirectory() async => null;

  @override
  void dispose() {}

  @override
  Stream<WebEngineEvent> eventsFor(String tabId) {
    return const Stream<WebEngineEvent>.empty();
  }

  @override
  Future<void> goBack(String tabId) async {}

  @override
  Future<void> goForward(String tabId) async {}

  @override
  Future<void> loadUrl(String tabId, String url) async {}

  @override
  Future<void> reload(String tabId) async {}

  @override
  Future<void> openDevTools(String tabId) async {}

  @override
  Future<void> revealDownloadInFolder(String path) async {}

  @override
  Future<void> stop(String tabId) async {}

  @override
  @override
  void updateSettings(AppSettings settings) {}
}
