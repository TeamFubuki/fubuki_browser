import 'dart:async';
import 'dart:collection';

import 'package:flutter/widgets.dart';

import '../engine/web_engine_adapter.dart';
import '../storage/bookmark_repository.dart';
import '../storage/history_repository.dart';
import '../storage/origin_permission_repository.dart';
import '../storage/settings_repository.dart';
import 'models/app_settings.dart';
import 'models/bookmark.dart';
import 'models/browser_tab.dart';
import 'models/history_entry.dart';
import 'models/origin_permission_decision.dart';
import 'services/search_query_resolver.dart';

class BrowserController extends ChangeNotifier {
  BrowserController({
    required BookmarkRepository bookmarkRepository,
    required HistoryRepository historyRepository,
    required OriginPermissionRepository originPermissionRepository,
    required SettingsRepository settingsRepository,
    required WebEngineAdapter engineAdapter,
  })  : _bookmarkRepository = bookmarkRepository,
        _historyRepository = historyRepository,
        _originPermissionRepository = originPermissionRepository,
        _settingsRepository = settingsRepository,
        _engineAdapter = engineAdapter;

  final BookmarkRepository _bookmarkRepository;
  final HistoryRepository _historyRepository;
  final OriginPermissionRepository _originPermissionRepository;
  final SettingsRepository _settingsRepository;
  final WebEngineAdapter _engineAdapter;

  final List<BrowserTab> _tabs = <BrowserTab>[];
  final List<Bookmark> _bookmarks = <Bookmark>[];
  final List<HistoryEntry> _history = <HistoryEntry>[];
  final Map<String, StreamSubscription<WebEngineEvent>> _subscriptions =
      <String, StreamSubscription<WebEngineEvent>>{};
  final Set<String> _closingTabIds = <String>{};
  final Map<String, Queue<_PendingPermissionPrompt>> _permissionPromptQueues =
      <String, Queue<_PendingPermissionPrompt>>{};
  final Map<String, Map<BrowserPermission, PermissionDecision>>
      _permissionDecisions =
      <String, Map<BrowserPermission, PermissionDecision>>{};

  AppSettings? _settings;
  String? _activeTabId;
  String? _focusedEngineTabId;

  List<BrowserTab> get tabs => List<BrowserTab>.unmodifiable(_tabs);
  List<Bookmark> get bookmarks => List<Bookmark>.unmodifiable(_bookmarks);
  List<HistoryEntry> get history => List<HistoryEntry>.unmodifiable(_history);
  AppSettings? get settings => _settings;
  String? get activeTabId => _activeTabId;
  bool get isActiveEngineFocused => _focusedEngineTabId == _activeTabId;
  PendingPermissionPromptView? get activePermissionPrompt {
    final activeTabId = _activeTabId;
    if (activeTabId == null) {
      return null;
    }
    final queue = _permissionPromptQueues[activeTabId];
    if (queue == null || queue.isEmpty) {
      return null;
    }
    return PendingPermissionPromptView.fromPrompt(queue.first);
  }

  BrowserTab? get activeTab {
    for (final tab in _tabs) {
      if (tab.id == _activeTabId) {
        return tab;
      }
    }
    return null;
  }

  Future<void> initialize() async {
    _settings = await _settingsRepository.load();
    final savedPermissionDecisions =
        await _originPermissionRepository.listAll();
    _hydratePermissionDecisions(savedPermissionDecisions);
    final effectiveSettings = _settings ?? AppSettings.defaults();
    _engineAdapter.updateSettings(effectiveSettings);
    await _engineAdapter.syncPermissionDecisions(savedPermissionDecisions);
    _bookmarks
      ..clear()
      ..addAll(await _bookmarkRepository.listAll());
    _history
      ..clear()
      ..addAll(await _historyRepository.listRecent());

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

      await _dismissPermissionPromptsForTab(tabId);
      await _subscriptions.remove(tabId)?.cancel();
      _debugLog('closeTab subscription cancelled tab=$tabId');

      await _engineAdapter.closeTab(tabId);
      _debugLog('closeTab engine close completed tab=$tabId');
    } finally {
      if (_focusedEngineTabId == tabId) {
        _focusedEngineTabId = null;
      }
      _closingTabIds.remove(tabId);
    }
  }

  Future<void> setActiveTab(String tabId) async {
    _activeTabId = tabId;
    notifyListeners();
  }

  Future<void> respondToActivePermissionPrompt({
    required bool allow,
    required bool remember,
  }) async {
    final activeTabId = _activeTabId;
    if (activeTabId == null) {
      return;
    }
    final queue = _permissionPromptQueues[activeTabId];
    if (queue == null || queue.isEmpty) {
      return;
    }

    final prompt = queue.removeFirst();
    if (remember) {
      final decision =
          allow ? PermissionDecision.allow : PermissionDecision.deny;
      await _originPermissionRepository.setPermissionDecision(
        prompt.origin,
        prompt.permission,
        decision,
      );
      _permissionDecisions.putIfAbsent(
        prompt.origin,
        () => <BrowserPermission, PermissionDecision>{},
      )[prompt.permission] = decision;
      await _engineAdapter.syncPermissionDecisions(
        _flattenPermissionDecisions(),
      );
    }

    _debugLog(
      'permission prompt responded tab=$activeTabId origin=${prompt.origin} allow=$allow remember=$remember',
    );
    await _engineAdapter.respondToPermissionPrompt(
      activeTabId,
      prompt.promptId,
      allow,
    );
    if (queue.isEmpty) {
      _permissionPromptQueues.remove(activeTabId);
    }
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
    await _bookmarkRepository.upsert(bookmark);
    _bookmarks
      ..removeWhere((item) => item.url == bookmark.url)
      ..insert(0, bookmark);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _settingsRepository.save(next);
    _engineAdapter.updateSettings(next);
    notifyListeners();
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

  Future<void> clearHistory() async {
    await _historyRepository.clear();
    _history.clear();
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
      case PermissionPromptRequestedEvent():
        unawaited(_handlePermissionPromptRequested(tabId, event));
      case EngineFocusChangedEvent():
        _focusedEngineTabId = event.focused
            ? tabId
            : (_focusedEngineTabId == tabId ? null : _focusedEngineTabId);
    }
    notifyListeners();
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

  Future<void> _handlePermissionPromptRequested(
    String tabId,
    PermissionPromptRequestedEvent event,
  ) async {
    final persistedDecision =
        _permissionDecisions[event.origin]?[event.permission];
    if (persistedDecision != null) {
      final allow = persistedDecision == PermissionDecision.allow;
      _debugLog(
        'permission prompt auto-resolved tab=$tabId origin=${event.origin} allow=$allow',
      );
      await _engineAdapter.respondToPermissionPrompt(
          tabId, event.promptId, allow);
      return;
    }

    final queue = _permissionPromptQueues.putIfAbsent(
      tabId,
      () => Queue<_PendingPermissionPrompt>(),
    );
    queue.add(
      _PendingPermissionPrompt(
        promptId: event.promptId,
        origin: event.origin,
        permission: event.permission,
      ),
    );
    _debugLog(
      'permission prompt queued tab=$tabId origin=${event.origin} depth=${queue.length}',
    );
    notifyListeners();
  }

  Future<void> _dismissPermissionPromptsForTab(String tabId) async {
    final queue = _permissionPromptQueues.remove(tabId);
    if (queue == null) {
      return;
    }
    while (queue.isNotEmpty) {
      final prompt = queue.removeFirst();
      await _engineAdapter.dismissPermissionPrompt(tabId, prompt.promptId);
    }
  }

  void _hydratePermissionDecisions(List<OriginPermissionDecision> decisions) {
    _permissionDecisions.clear();
    for (final decision in decisions) {
      _permissionDecisions.putIfAbsent(
        decision.origin,
        () => <BrowserPermission, PermissionDecision>{},
      )[decision.permission] = decision.decision;
    }
  }

  List<OriginPermissionDecision> _flattenPermissionDecisions() {
    final decisions = <OriginPermissionDecision>[];
    for (final originEntry in _permissionDecisions.entries) {
      for (final permissionEntry in originEntry.value.entries) {
        decisions.add(
          OriginPermissionDecision(
            origin: originEntry.key,
            permission: permissionEntry.key,
            decision: permissionEntry.value,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
      }
    }
    return decisions;
  }
}

class PendingPermissionPromptView {
  const PendingPermissionPromptView({
    required this.promptId,
    required this.origin,
    required this.permission,
  });

  final int promptId;
  final String origin;
  final BrowserPermission permission;

  String get displayHost {
    final uri = Uri.tryParse(origin);
    if (uri == null || uri.host.isEmpty) {
      return origin;
    }
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  factory PendingPermissionPromptView.fromPrompt(
      _PendingPermissionPrompt prompt) {
    return PendingPermissionPromptView(
      promptId: prompt.promptId,
      origin: prompt.origin,
      permission: prompt.permission,
    );
  }
}

class _PendingPermissionPrompt {
  const _PendingPermissionPrompt({
    required this.promptId,
    required this.origin,
    required this.permission,
  });

  final int promptId;
  final String origin;
  final BrowserPermission permission;
}
