import 'dart:async';

import 'package:flutter/widgets.dart';

import '../engine/web_engine_adapter.dart';
import '../storage/bookmark_repository.dart';
import '../storage/history_repository.dart';
import '../storage/settings_repository.dart';
import 'models/address_suggestion.dart';
import 'models/app_settings.dart';
import 'models/bookmark.dart';
import 'models/browser_download.dart';
import 'models/browser_tab.dart';
import 'models/history_entry.dart';
import 'services/search_query_resolver.dart';

class BrowserController extends ChangeNotifier {
  BrowserController({
    required BookmarkRepository bookmarkRepository,
    required HistoryRepository historyRepository,
    required SettingsRepository settingsRepository,
    required WebEngineAdapter engineAdapter,
  })  : _bookmarkRepository = bookmarkRepository,
        _historyRepository = historyRepository,
        _settingsRepository = settingsRepository,
        _engineAdapter = engineAdapter;

  final BookmarkRepository _bookmarkRepository;
  final HistoryRepository _historyRepository;
  final SettingsRepository _settingsRepository;
  final WebEngineAdapter _engineAdapter;

  final List<BrowserTab> _tabs = <BrowserTab>[];
  final List<Bookmark> _bookmarks = <Bookmark>[];
  final List<HistoryEntry> _history = <HistoryEntry>[];
  final Map<String, StreamSubscription<WebEngineEvent>> _subscriptions =
      <String, StreamSubscription<WebEngineEvent>>{};
  final Map<String, Map<int, BrowserDownload>> _downloadsByTab =
      <String, Map<int, BrowserDownload>>{};
  final Set<String> _closingTabIds = <String>{};

  AppSettings? _settings;
  String? _activeTabId;

  List<BrowserTab> get tabs => List<BrowserTab>.unmodifiable(_tabs);
  List<Bookmark> get bookmarks => List<Bookmark>.unmodifiable(_bookmarks);
  List<HistoryEntry> get history => List<HistoryEntry>.unmodifiable(_history);
  AppSettings? get settings => _settings;
  String? get activeTabId => _activeTabId;
  List<BrowserDownload> get activeDownloads {
    final tabId = _activeTabId;
    if (tabId == null) {
      return const <BrowserDownload>[];
    }
    final downloads =
        _downloadsByTab[tabId]?.values.toList() ?? <BrowserDownload>[];
    downloads.sort(_compareDownloads);
    return List<BrowserDownload>.unmodifiable(downloads);
  }

  BrowserDownload? get activeDownload {
    final downloads = activeDownloads;
    return downloads.isEmpty ? null : downloads.first;
  }

  bool get canChooseDownloadDirectory =>
      _engineAdapter.capabilities.supportsCustomDownloadDirectory;

  bool get canRevealDownloadInFolder =>
      _engineAdapter.capabilities.supportsRevealDownloadInFolder;

  bool get isActiveTabBookmarked {
    final tab = activeTab;
    if (tab == null || tab.url.isEmpty) {
      return false;
    }
    return _bookmarks.any((bookmark) => bookmark.url == tab.url);
  }

  BrowserTab? get activeTab {
    for (final tab in _tabs) {
      if (tab.id == _activeTabId) {
        return tab;
      }
    }
    return null;
  }

  Future<void> initializeCore() async {
    _settings = await _settingsRepository.load();
    final effectiveSettings = _settings ?? AppSettings.defaults();
    _engineAdapter.updateSettings(effectiveSettings);

    if (_tabs.isEmpty) {
      await openNewTab(
        makeActive: true,
        initialUrl: effectiveSettings.usesFubukiStart
            ? null
            : effectiveSettings.resolvedHomepageUrl,
      );
    } else {
      notifyListeners();
    }
  }

  Future<void> initializeRest() async {
    _bookmarks
      ..clear()
      ..addAll(await _bookmarkRepository.listAll());
    _history
      ..clear()
      ..addAll(await _historyRepository.listRecent());
    notifyListeners();
  }

  Future<void> openNewTab({bool makeActive = true, String? initialUrl}) async {
    final settings = _settings ?? AppSettings.defaults();
    final resolvedInitialUrl = initialUrl ??
        (settings.usesFubukiStart ? null : settings.resolvedHomepageUrl);
    final tab = BrowserTab.create(homepage: resolvedInitialUrl);
    _tabs.add(tab);
    await _engineAdapter.createTab(tab.id);
    _subscriptions[tab.id] = _engineAdapter.eventsFor(tab.id).listen(
          (event) => _handleEngineEvent(tab.id, event),
        );
    if (makeActive) {
      _activeTabId = tab.id;
    }
    notifyListeners();
    if (resolvedInitialUrl != null && resolvedInitialUrl.isNotEmpty) {
      await loadInTab(tab.id, resolvedInitialUrl);
    }
  }

  Future<void> closeTab(String tabId) async {
    _debugLog(
      'closeTab requested tab=$tabId active=$_activeTabId count=${_tabs.length}',
    );
    if (_tabs.length == 1) {
      _debugLog('closeTab ignored because this is the last tab');
      return;
    }
    final tabIndex = _tabs.indexWhere((tab) => tab.id == tabId);
    if (tabIndex == -1) {
      _debugLog('closeTab ignored because tab was not found');
      return;
    }
    if (!_closingTabIds.add(tabId)) {
      _debugLog('closeTab ignored because tab is already closing');
      return;
    }

    try {
      final wasActiveTab = _activeTabId == tabId;
      final replacementIndex = tabIndex == 0 ? 0 : tabIndex - 1;
      _tabs.removeAt(tabIndex);

      if (wasActiveTab) {
        _activeTabId = _tabs[replacementIndex].id;
      }

      notifyListeners();
      _debugLog(
        'closeTab state updated tab=$tabId nextActive=$_activeTabId count=${_tabs.length}',
      );

      await _subscriptions.remove(tabId)?.cancel();
      _downloadsByTab.remove(tabId);
      _debugLog('closeTab subscription cancelled tab=$tabId');

      await _engineAdapter.closeTab(tabId);
      _debugLog('closeTab engine close completed tab=$tabId');
    } finally {
      _closingTabIds.remove(tabId);
    }
  }

  Future<void> setActiveTab(String tabId) async {
    _activeTabId = tabId;
    notifyListeners();
  }

  Future<void> submitAddress(String input) async {
    final tab = activeTab;
    if (tab == null) {
      return;
    }
    final settings = _settings ?? AppSettings.defaults();
    final targetUrl = SearchQueryResolver.resolve(input, settings.searchEngine);
    if (targetUrl.isEmpty) {
      return;
    }
    await loadInTab(tab.id, targetUrl);
  }

  Future<void> loadInTab(String tabId, String url) async {
    _updateTab(
      tabId,
      (tab) => tab.copyWith(
        url: url,
        faviconUrl: '',
        isLoading: true,
        progress: 0,
        showNewTabPage: false,
        canGoBack: tab.canGoBack,
        canGoForward: tab.canGoForward,
        errorText: null,
        failedUrl: null,
        errorCode: null,
      ),
    );
    await _engineAdapter.loadUrl(tabId, url);
    notifyListeners();
  }

  Future<void> goBack() async {
    final tab = activeTab;
    if (tab == null) {
      return;
    }
    await _engineAdapter.goBack(tab.id);
  }

  Future<void> goForward() async {
    final tab = activeTab;
    if (tab == null) {
      return;
    }
    await _engineAdapter.goForward(tab.id);
  }

  Future<void> reload() async {
    final tab = activeTab;
    if (tab == null) {
      return;
    }
    await _engineAdapter.reload(tab.id);
  }

  Future<void> stop() async {
    final tab = activeTab;
    if (tab == null) {
      return;
    }
    await _engineAdapter.stop(tab.id);
  }

  Future<void> saveBookmark() async {
    final tab = activeTab;
    if (tab == null || tab.url.isEmpty) {
      return;
    }
    final bookmark = Bookmark.create(url: tab.url, title: tab.title);
    await _bookmarkRepository.save(bookmark);
    _bookmarks
      ..removeWhere((item) => item.url == bookmark.url)
      ..insert(0, bookmark);
    notifyListeners();
  }

  Future<void> deleteBookmark(String id) async {
    await _bookmarkRepository.delete(id);
    _bookmarks.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> renameBookmark(String id, String title) async {
    final nextTitle = title.trim();
    if (nextTitle.isEmpty) {
      return;
    }
    await _bookmarkRepository.updateTitle(id, nextTitle);
    final index = _bookmarks.indexWhere((item) => item.id == id);
    if (index != -1) {
      _bookmarks[index] = _bookmarks[index].copyWith(title: nextTitle);
      notifyListeners();
    }
  }

  Future<void> removeBookmarkByUrl(String url) async {
    if (url.isEmpty) {
      return;
    }
    await _bookmarkRepository.deleteByUrl(url);
    final before = _bookmarks.length;
    _bookmarks.removeWhere((item) => item.url == url);
    if (_bookmarks.length != before) {
      notifyListeners();
    }
  }

  Future<void> toggleBookmarkForActiveTab() async {
    final tab = activeTab;
    if (tab == null || tab.url.isEmpty) {
      return;
    }
    final existing = _bookmarks.where((item) => item.url == tab.url).toList();
    if (existing.isNotEmpty) {
      await removeBookmarkByUrl(tab.url);
      return;
    }
    await saveBookmark();
  }

  Future<List<Bookmark>> searchBookmarks(String query) async {
    return _bookmarkRepository.search(query);
  }

  Future<List<HistoryEntry>> searchHistory(String query) async {
    return _historyRepository.search(query);
  }

  Future<List<AddressSuggestion>> getAddressSuggestions(String query) async {
    if (query.trim().isEmpty) {
      final recentHistory = _historyRepository.listRecent(limit: 10);
      return recentHistory.then((entries) =>
          entries.map((e) => AddressSuggestion.fromHistory(e)).toList());
    }
    final sanitized = query.trim().toLowerCase();
    final historyResults = await _historyRepository.search(sanitized);
    final bookmarkResults = await _bookmarkRepository.search(sanitized);

    final suggestions = <AddressSuggestion>[];
    suggestions.addAll(
        historyResults.take(6).map((e) => AddressSuggestion.fromHistory(e)));
    suggestions.addAll(
        bookmarkResults.take(4).map((e) => AddressSuggestion.fromBookmark(e)));

    final seen = <String>{};
    return suggestions.where((s) => seen.add(s.url)).toList();
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _settingsRepository.save(next);
    _engineAdapter.updateSettings(next);
    notifyListeners();
  }

  Future<bool> chooseDownloadDirectory() async {
    if (!canChooseDownloadDirectory) {
      return false;
    }
    final selectedPath = await _engineAdapter.pickDownloadDirectory();
    if (selectedPath == null) {
      return false;
    }
    final settings = _settings ?? AppSettings.defaults();
    await updateSettings(
      settings.copyWith(downloadDirectoryPath: selectedPath),
    );
    return true;
  }

  Future<void> clearDownloadDirectory() async {
    final settings = _settings ?? AppSettings.defaults();
    await updateSettings(settings.copyWith(downloadDirectoryPath: null));
  }

  Future<String?> revealDownloadInFolder(String path) async {
    if (path.trim().isEmpty) {
      return null;
    }
    if (!canRevealDownloadInFolder) {
      return 'unsupported';
    }
    try {
      await _engineAdapter.revealDownloadInFolder(path);
      return null;
    } catch (_) {
      return 'failed';
    }
  }

  void dismissDownload(int downloadId) {
    final tabId = _activeTabId;
    if (tabId == null) {
      return;
    }
    final downloads = _downloadsByTab[tabId];
    if (downloads == null || downloads.remove(downloadId) == null) {
      return;
    }
    if (downloads.isEmpty) {
      _downloadsByTab.remove(tabId);
    }
    notifyListeners();
  }

  Future<void> resetSettings() async {
    await updateSettings(AppSettings.defaults());
  }

  Future<void> openSettingsHome() async {
    final settings = _settings ?? AppSettings.defaults();
    if (settings.usesFubukiStart) {
      final active = activeTab;
      if (active == null) {
        await openNewTab(makeActive: true);
        return;
      }
      _updateTab(
        active.id,
        (tab) => tab.copyWith(
          url: '',
          faviconUrl: '',
          isLoading: false,
          progress: 0,
          showNewTabPage: true,
          title: 'New Tab',
          canGoBack: false,
          canGoForward: false,
          errorText: null,
          failedUrl: null,
          errorCode: null,
        ),
      );
      notifyListeners();
      return;
    }
    final homepageUrl = settings.resolvedHomepageUrl;
    final active = activeTab;
    if (active != null && active.url == homepageUrl) {
      return;
    }
    if (active == null) {
      await openNewTab(makeActive: true, initialUrl: homepageUrl);
      return;
    }
    await loadInTab(active.id, homepageUrl);
  }

  Future<void> activateAdjacentTab({required bool forward}) async {
    if (_tabs.isEmpty || _activeTabId == null) {
      return;
    }
    final currentIndex = _tabs.indexWhere((tab) => tab.id == _activeTabId);
    if (currentIndex == -1) {
      return;
    }
    final offset = forward ? 1 : -1;
    final nextIndex = (currentIndex + offset) % _tabs.length;
    _activeTabId = _tabs[nextIndex < 0 ? _tabs.length - 1 : nextIndex].id;
    notifyListeners();
  }

  void reorderTab((int, int) move) {
    final (oldIndex, newIndex) = move;
    if (oldIndex < 0 || oldIndex >= _tabs.length) return;
    if (newIndex < 0 || newIndex >= _tabs.length) return;
    if (oldIndex == newIndex) return;

    final tab = _tabs.removeAt(oldIndex);
    _tabs.insert(newIndex, tab);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _historyRepository.clear();
    _history.clear();
    notifyListeners();
  }

  Future<void> deleteHistoryEntry(String id) async {
    await _historyRepository.delete(id);
    _history.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Widget buildEngineView(String tabId) {
    return _engineAdapter.buildView(tabId);
  }

  Future<void> _recordHistory(String url, String title) async {
    if (url.isEmpty) {
      return;
    }
    final entry = HistoryEntry.create(url: url, title: title);
    await _historyRepository.insert(entry);
    _history
      ..removeWhere((item) => item.url == entry.url)
      ..insert(0, entry);
    notifyListeners();
  }

  void _handleEngineEvent(String tabId, WebEngineEvent event) {
    if (!_tabs.any((tab) => tab.id == tabId)) {
      return;
    }

    switch (event) {
      case PageMetadataChangedEvent():
        _updateTab(
          tabId,
          (tab) {
            final urlChanged = event.url != null && event.url != tab.url;

            return tab.copyWith(
              title: event.title ?? tab.title,
              url: event.url ?? tab.url,
              faviconUrl:
                  event.faviconUrl ?? (urlChanged ? '' : tab.faviconUrl),
              errorText: urlChanged ? null : tab.errorText,
              failedUrl: urlChanged ? null : tab.failedUrl,
              errorCode: urlChanged ? null : tab.errorCode,
            );
          },
        );
      case LoadStateChangedEvent():
        _updateTab(
          tabId,
          (tab) => tab.copyWith(
            isLoading: event.isLoading,
            progress: event.progress ?? tab.progress,
          ),
        );
        if (!event.isLoading) {
          final index = _tabs.indexWhere((tab) => tab.id == tabId);
          if (index != -1) {
            final current = _tabs[index];
            unawaited(_recordHistory(current.url, current.title));
          }
        }
      case NavigationStateChangedEvent():
        _updateTab(
          tabId,
          (tab) {
            final urlChanged = event.url != null && event.url != tab.url;
            final nextUrl = event.url ?? tab.url;
            return tab.copyWith(
              url: nextUrl,
              canGoBack: event.canGoBack ?? tab.canGoBack,
              canGoForward: event.canGoForward ?? tab.canGoForward,
              isLoading: event.isLoading ?? tab.isLoading,
              progress: event.progress ?? tab.progress,
              faviconUrl: urlChanged ? '' : tab.faviconUrl,
              errorText: urlChanged ? null : tab.errorText,
              failedUrl: urlChanged ? null : tab.failedUrl,
              errorCode: urlChanged ? null : tab.errorCode,
            );
          },
        );
      case LoadErrorEvent():
        _updateTab(
          tabId,
          (tab) => tab.copyWith(
            isLoading: false,
            progress: 0,
            showNewTabPage: false,
            errorText: event.errorText,
            failedUrl: event.failedUrl ?? tab.url,
            errorCode: event.code,
          ),
        );
      case PopupRequestedEvent():
        if (event.targetUrl.trim().isNotEmpty) {
          unawaited(
            openNewTab(
              makeActive: true,
              initialUrl: event.targetUrl,
            ),
          );
        }
      case DownloadStateChangedEvent():
        final downloads = _downloadsByTab.putIfAbsent(
          tabId,
          () => <int, BrowserDownload>{},
        );
        downloads[event.downloadId] = BrowserDownload(
          id: event.downloadId,
          fileName: event.fileName,
          status: event.status,
          progress: event.progress,
          receivedBytes: event.receivedBytes,
          totalBytes: event.totalBytes,
          fullPath: event.fullPath,
          message: event.message,
        );
    }
    notifyListeners();
  }

  static int _compareDownloads(BrowserDownload a, BrowserDownload b) {
    final aActive = a.status == BrowserDownloadStatus.inProgress;
    final bActive = b.status == BrowserDownloadStatus.inProgress;
    if (aActive != bActive) {
      return aActive ? -1 : 1;
    }
    return b.id.compareTo(a.id);
  }

  void _updateTab(String tabId, BrowserTab Function(BrowserTab tab) transform) {
    final index = _tabs.indexWhere((tab) => tab.id == tabId);
    if (index == -1) {
      return;
    }
    _tabs[index] = transform(_tabs[index]);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _engineAdapter.dispose();
    super.dispose();
  }

  void _debugLog(String message) {
    debugPrint('[BrowserController] $message');
  }
}
