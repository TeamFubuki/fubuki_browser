import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/browser_download.dart';
import '../../core/models/browser_tab.dart';
import '../../core/models/history_entry.dart';
import '../../core/services/search_query_resolver.dart';
import '../localization/app_localizations.dart';
import 'settings_screen.dart';
import '../widgets/browser_toolbar.dart';
import '../widgets/browser_surface.dart';
import '../widgets/command_bar.dart';
import '../widgets/history_bookmark_drawer.dart';
import '../widgets/tab_strip.dart';

class BrowserChromeMetrics {
  const BrowserChromeMetrics._();

  static const double macOsTitleBarTopInset = 25.5;
  static const double macOsTrafficLightsInset = 72;
  static const double macOsToolbarLeadingGap = 0;
  static const double macOsSurfaceTopInset = 6;
  static const double macOsVerticalToolbarTopInset = 8;
  static const double defaultHeaderTopInset = 4;
  static const double defaultSurfaceTopInset = 8;

  static double headerTopInset({required bool isMacOS}) {
    return isMacOS ? macOsTitleBarTopInset : defaultHeaderTopInset;
  }

  static double leadingInset({required bool isMacOS}) {
    return isMacOS ? macOsTrafficLightsInset : 0.0;
  }

  static double toolbarLeadingGap({required bool isMacOS}) {
    return isMacOS ? macOsToolbarLeadingGap : 0.0;
  }

  static double surfaceTopInset({required bool isMacOS}) {
    return isMacOS ? macOsSurfaceTopInset : defaultSurfaceTopInset;
  }

  static double verticalToolbarTopInset({required bool isMacOS}) {
    return isMacOS ? macOsVerticalToolbarTopInset : 0.0;
  }
}

FubukiCommandBarEntry buildHistoryCommandBarEntry(HistoryEntry item) {
  return FubukiCommandBarEntry(
    // History URLs can repeat across visits, so the command bar entry id must
    // stay unique per stored row to avoid key collisions in the list.
    id: 'history:${item.id}',
    title: item.title,
    subtitle: item.url,
    type: FubukiCommandBarEntryType.history,
    icon: Icons.history_rounded,
  );
}

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final TextEditingController _addressController = TextEditingController();
  final FocusNode _addressFocusNode = FocusNode();
  final FocusNode _chromeFocusNode = FocusNode(debugLabel: 'browser-chrome');
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _lastHandledShortcutSignature;
  bool _isCommandBarOpen = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _openSettings() async {
    _scaffoldKey.currentState?.closeEndDrawer();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _toggleBookmark(BrowserController controller) async {
    final wasBookmarked = controller.isActiveTabBookmarked;
    await controller.toggleBookmarkForActiveTab();
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          wasBookmarked ? l10n.bookmarkRemoved : l10n.bookmarkSaved,
        ),
      ),
    );
  }

  void _focusAddressBar() {
    _addressFocusNode.requestFocus();
    _addressController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _addressController.text.length,
    );
  }

  void _openCommandBar() {
    _scaffoldKey.currentState?.closeEndDrawer();
    setState(() {
      _isCommandBarOpen = true;
    });
  }

  void _closeCommandBar() {
    if (!_isCommandBarOpen) {
      return;
    }
    setState(() {
      _isCommandBarOpen = false;
    });
    _chromeFocusNode.requestFocus();
  }

  void _closeTab(BrowserController controller, String tabId) {
    unawaited(controller.closeTab(tabId));
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted) {
      return false;
    }

    if (_isCommandBarOpen) {
      return false;
    }

    final controller = context.read<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();
    final isMacOS = Platform.isMacOS;

    for (final action in BrowserShortcutAction.values) {
      final binding = settings.bindingFor(action);
      if (!binding.matchesKeyEvent(event, isMacOS: isMacOS)) {
        continue;
      }
      if (_shouldIgnoreShortcut(action, binding)) {
        return false;
      }
      final signature = _shortcutSignature(event);
      if (_lastHandledShortcutSignature == signature) {
        return true;
      }
      _lastHandledShortcutSignature = signature;
      _runShortcutAction(action, controller);
      return true;
    }

    return false;
  }

  String _shortcutSignature(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    return [
      event.runtimeType,
      event.logicalKey.keyId,
      event.timeStamp.inMicroseconds,
      keyboard.isMetaPressed,
      keyboard.isControlPressed,
      keyboard.isShiftPressed,
      keyboard.isAltPressed,
    ].join(':');
  }

  bool _shouldIgnoreShortcut(
    BrowserShortcutAction action,
    ShortcutBinding binding,
  ) {
    if (action == BrowserShortcutAction.focusAddressBar &&
        binding.id == 'slash' &&
        _addressFocusNode.hasFocus) {
      return true;
    }
    return false;
  }

  void _runShortcutAction(
    BrowserShortcutAction action,
    BrowserController controller,
  ) {
    switch (action) {
      case BrowserShortcutAction.openCommandBar:
        _openCommandBar();
        return;
      case BrowserShortcutAction.newTab:
        controller.openNewTab(makeActive: true);
        return;
      case BrowserShortcutAction.closeTab:
        final activeId = controller.activeTabId;
        if (activeId != null) {
          _closeTab(controller, activeId);
        }
        return;
      case BrowserShortcutAction.focusAddressBar:
        _focusAddressBar();
        return;
      case BrowserShortcutAction.toggleBookmark:
        unawaited(_toggleBookmark(controller));
        return;
      case BrowserShortcutAction.reloadPage:
        controller.reload();
        return;
      case BrowserShortcutAction.nextTab:
        controller.activateAdjacentTab(forward: true);
        return;
      case BrowserShortcutAction.previousTab:
        controller.activateAdjacentTab(forward: false);
        return;
      case BrowserShortcutAction.openSettings:
        _openSettings();
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final activeTab = controller.activeTab;
    final settings = controller.settings ?? AppSettings.defaults();
    if (!_addressFocusNode.hasFocus &&
        activeTab != null &&
        _addressController.text != activeTab.url) {
      _addressController.text = activeTab.url;
      _addressController.selection = TextSelection.collapsed(
        offset: _addressController.text.length,
      );
    }

    final isMacOS = Platform.isMacOS;

    final body = Focus(
      autofocus: true,
      focusNode: _chromeFocusNode,
      onKeyEvent: (_, event) {
        return _handleKeyEvent(event)
            ? KeyEventResult.handled
            : KeyEventResult.ignored;
      },
      child: settings.useVerticalTabs
          ? _buildVerticalLayout(
              context,
              controller: controller,
              settings: settings,
              isMacOS: isMacOS,
            )
          : _buildHorizontalLayout(
              context,
              controller: controller,
              settings: settings,
              isMacOS: isMacOS,
            ),
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: colorScheme.surfaceContainerLowest,
      endDrawer: HistoryBookmarkDrawer(
        onOpenSettings: _openSettings,
      ),
      body: Stack(
        children: [
          body,
          if (_isCommandBarOpen)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _closeCommandBar,
                  child: SafeArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          18,
                          isMacOS ? 38 : 18,
                          18,
                          18,
                        ),
                        child: GestureDetector(
                          onTap: () {},
                          child: FubukiCommandBar(
                            title: l10n.commandBar,
                            hintText: l10n.commandBarHint,
                            emptyText: l10n.commandBarEmpty,
                            executionErrorText: l10n.commandBarExecutionError,
                            entriesBuilder: (query) {
                              return _buildCommandBarEntries(
                                controller,
                                l10n,
                                query,
                              );
                            },
                            entryTypeLabelBuilder: (type) {
                              return _commandBarTypeLabel(l10n, type);
                            },
                            onExecute: (entry) async {
                              await _executeCommandBarEntry(
                                controller,
                                entry,
                                l10n,
                              );
                              if (mounted) {
                                _closeCommandBar();
                              }
                            },
                            onClose: _closeCommandBar,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<FubukiCommandBarEntry> _buildCommandBarEntries(
    BrowserController controller,
    AppLocalizations l10n,
    String query,
  ) {
    final normalizedQuery = query.trim().toLowerCase();
    final scoredEntries = <_ScoredCommandBarEntry>[];
    final settings = controller.settings ?? AppSettings.defaults();

    _addIndexedCommandBarEntries(
      scoredEntries: scoredEntries,
      normalizedQuery: normalizedQuery,
      enabled: settings.isCommandBarSectionEnabled(CommandBarSection.commands),
      items: _commandDefinitions(l10n),
      scoreForIndex: (index) => 1200,
      searchTerms: (command) => [
        command.title,
        if (command.subtitle != null) command.subtitle!,
        ...command.keywords,
      ],
      entryBuilder: (command) => FubukiCommandBarEntry(
        id: 'command:${command.id}',
        title: command.title,
        subtitle: command.subtitle,
        type: FubukiCommandBarEntryType.command,
        icon: command.icon,
      ),
    );
    _addIndexedCommandBarEntries(
      scoredEntries: scoredEntries,
      normalizedQuery: normalizedQuery,
      enabled: settings.isCommandBarSectionEnabled(CommandBarSection.tabs),
      items: controller.tabs,
      scoreForIndex: (index) => 900 - index,
      searchTerms: (tab) => [tab.title, tab.url],
      entryBuilder: (tab) => FubukiCommandBarEntry(
        id: 'tab:${tab.id}',
        title: tab.title,
        subtitle: tab.url,
        type: FubukiCommandBarEntryType.tab,
        icon: Icons.tab_rounded,
      ),
    );
    _addIndexedCommandBarEntries(
      scoredEntries: scoredEntries,
      normalizedQuery: normalizedQuery,
      enabled: settings.isCommandBarSectionEnabled(CommandBarSection.bookmarks),
      items: controller.bookmarks,
      scoreForIndex: (index) => 700 - index,
      searchTerms: (bookmark) => [bookmark.title, bookmark.url],
      entryBuilder: (bookmark) => FubukiCommandBarEntry(
        id: 'bookmark:${bookmark.url}',
        title: bookmark.title,
        subtitle: bookmark.url,
        type: FubukiCommandBarEntryType.bookmark,
        icon: Icons.bookmark_rounded,
      ),
    );
    _addIndexedCommandBarEntries(
      scoredEntries: scoredEntries,
      normalizedQuery: normalizedQuery,
      enabled: settings.isCommandBarSectionEnabled(CommandBarSection.history),
      items: controller.history,
      scoreForIndex: (index) => 500 - index,
      searchTerms: (item) => [item.title, item.url],
      entryBuilder: buildHistoryCommandBarEntry,
    );

    final trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty &&
        settings.isCommandBarSectionEnabled(CommandBarSection.actions)) {
      if (SearchQueryResolver.looksLikeUrl(trimmedQuery)) {
        scoredEntries.add(
          _ScoredCommandBarEntry(
            score: 1000,
            entry: FubukiCommandBarEntry(
              id: 'url:$trimmedQuery',
              title: l10n.commandBarOpenUrl,
              subtitle: trimmedQuery,
              type: FubukiCommandBarEntryType.url,
              icon: Icons.north_east_rounded,
            ),
          ),
        );
      } else {
        scoredEntries.add(
          _ScoredCommandBarEntry(
            score: 820,
            entry: FubukiCommandBarEntry(
              id: 'search:$trimmedQuery',
              title: l10n.commandBarSearchQuery,
              subtitle: trimmedQuery,
              type: FubukiCommandBarEntryType.search,
              icon: Icons.search_rounded,
            ),
          ),
        );
      }
    }

    scoredEntries.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) {
        return scoreCompare;
      }
      return a.entry.title.toLowerCase().compareTo(b.entry.title.toLowerCase());
    });
    return scoredEntries
        .take(settings.commandBarMaxResults)
        .map((item) => item.entry)
        .toList();
  }

  void _addIndexedCommandBarEntries<T>({
    required List<_ScoredCommandBarEntry> scoredEntries,
    required String normalizedQuery,
    required bool enabled,
    required List<T> items,
    required int Function(int index) scoreForIndex,
    required List<String> Function(T item) searchTerms,
    required FubukiCommandBarEntry Function(T item) entryBuilder,
  }) {
    if (!enabled) {
      return;
    }

    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      final score = _matchScore(normalizedQuery, searchTerms(item));
      if (score == null) {
        continue;
      }
      scoredEntries.add(
        _ScoredCommandBarEntry(
          score: score + scoreForIndex(index),
          entry: entryBuilder(item),
        ),
      );
    }
  }

  List<_CommandBarCommandDefinition> _commandDefinitions(
    AppLocalizations l10n,
  ) {
    return [
      _CommandBarCommandDefinition(
        id: 'new_tab',
        title: l10n.openNewTabAction,
        subtitle: 'Cmd/Ctrl+T',
        icon: Icons.add_box_rounded,
        keywords: ['new tab', 'open tab', '新しいタブ'],
      ),
      _CommandBarCommandDefinition(
        id: 'close_tab',
        title: l10n.closeCurrentTabAction,
        subtitle: 'Cmd/Ctrl+W',
        icon: Icons.close_rounded,
        keywords: ['close tab', '閉じる', 'タブを閉じる'],
      ),
      _CommandBarCommandDefinition(
        id: 'reload',
        title: l10n.reload,
        subtitle: 'Cmd/Ctrl+R',
        icon: Icons.refresh_rounded,
        keywords: ['reload', 'refresh', '再読み込み'],
      ),
      _CommandBarCommandDefinition(
        id: 'back',
        title: l10n.back,
        icon: Icons.arrow_back_rounded,
        keywords: ['back', '戻る'],
      ),
      _CommandBarCommandDefinition(
        id: 'forward',
        title: l10n.forward,
        icon: Icons.arrow_forward_rounded,
        keywords: ['forward', '進む'],
      ),
      _CommandBarCommandDefinition(
        id: 'settings',
        title: l10n.openSettingsAction,
        subtitle: 'Cmd/Ctrl+,',
        icon: Icons.settings_rounded,
        keywords: ['settings', 'preferences', '設定'],
      ),
      _CommandBarCommandDefinition(
        id: 'fubuki_start',
        title: l10n.openFubukiStartAction,
        icon: Icons.home_rounded,
        keywords: ['fubuki start', 'home', 'start', 'ホーム'],
      ),
      _CommandBarCommandDefinition(
        id: 'clear_history',
        title: l10n.clearHistory,
        icon: Icons.delete_sweep_rounded,
        keywords: ['clear history', 'delete history', '履歴', '消去'],
      ),
    ];
  }

  int? _matchScore(String normalizedQuery, Iterable<String> values) {
    if (normalizedQuery.isEmpty) {
      return 1;
    }
    var bestScore = -1;
    for (final rawValue in values) {
      final value = rawValue.toLowerCase();
      if (value == normalizedQuery) {
        bestScore = bestScore < 1000 ? 1000 : bestScore;
        continue;
      }
      if (value.startsWith(normalizedQuery)) {
        bestScore = bestScore < 800 ? 800 : bestScore;
        continue;
      }
      final index = value.indexOf(normalizedQuery);
      if (index != -1) {
        final partialScore = 600 - index.clamp(0, 400);
        bestScore = bestScore < partialScore ? partialScore : bestScore;
      }
    }
    return bestScore == -1 ? null : bestScore;
  }

  String _commandBarTypeLabel(
    AppLocalizations l10n,
    FubukiCommandBarEntryType type,
  ) {
    return switch (type) {
      FubukiCommandBarEntryType.command => l10n.commandTypeCommand,
      FubukiCommandBarEntryType.tab => l10n.commandTypeTab,
      FubukiCommandBarEntryType.bookmark => l10n.commandTypeBookmark,
      FubukiCommandBarEntryType.history => l10n.commandTypeHistory,
      FubukiCommandBarEntryType.url => l10n.commandTypeUrl,
      FubukiCommandBarEntryType.search => l10n.commandTypeSearch,
    };
  }

  Future<void> _executeCommandBarEntry(
    BrowserController controller,
    FubukiCommandBarEntry entry,
    AppLocalizations l10n,
  ) async {
    if (entry.id.startsWith('command:')) {
      final commandId = entry.id.substring('command:'.length);
      switch (commandId) {
        case 'new_tab':
          await controller.openNewTab(makeActive: true);
          return;
        case 'close_tab':
          final activeId = controller.activeTabId;
          if (activeId != null) {
            _closeTab(controller, activeId);
          }
          return;
        case 'reload':
          await controller.reload();
          return;
        case 'back':
          await controller.goBack();
          return;
        case 'forward':
          await controller.goForward();
          return;
        case 'settings':
          await _openSettings();
          return;
        case 'fubuki_start':
          await controller.openSettingsHome();
          return;
        case 'clear_history':
          await controller.clearHistory();
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.browsingHistoryCleared)),
          );
          return;
      }
    }

    if (entry.id.startsWith('tab:')) {
      await controller.setActiveTab(entry.id.substring('tab:'.length));
      return;
    }

    if (entry.id.startsWith('bookmark:')) {
      await controller.submitAddress(entry.id.substring('bookmark:'.length));
      return;
    }

    if (entry.id.startsWith('history:')) {
      if (entry.subtitle == null || entry.subtitle!.isEmpty) {
        return;
      }
      await controller.submitAddress(entry.subtitle!);
      return;
    }

    if (entry.id.startsWith('url:')) {
      await controller.submitAddress(entry.id.substring('url:'.length));
      return;
    }

    if (entry.id.startsWith('search:')) {
      await controller.submitAddress(entry.id.substring('search:'.length));
    }
  }

  Widget _buildHorizontalLayout(
    BuildContext context, {
    required BrowserController controller,
    required AppSettings settings,
    required bool isMacOS,
  }) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final activeTab = controller.activeTab;
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color:
                (isMacOS ? colorScheme.surfaceContainer : colorScheme.surface)
                    .withValues(alpha: 0.74),
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.42),
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              10,
              BrowserChromeMetrics.headerTopInset(isMacOS: isMacOS),
              10,
              6,
            ),
            child: Column(
              children: [
                TabStrip(
                  tabs: controller.tabs,
                  activeTabId: controller.activeTabId,
                  leadingInset:
                      BrowserChromeMetrics.leadingInset(isMacOS: isMacOS),
                  vertical: false,
                  newTabLabel: l10n.newTab,
                  onAddTab: () {
                    controller.openNewTab(makeActive: true);
                  },
                  onCloseTab: (tabId) {
                    _closeTab(controller, tabId);
                  },
                  onSelectTab: (tabId) {
                    controller.setActiveTab(tabId);
                  },
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: EdgeInsets.only(
                    left: BrowserChromeMetrics.toolbarLeadingGap(
                      isMacOS: isMacOS,
                    ),
                  ),
                  child: BrowserToolbar(
                    addressController: _addressController,
                    addressFocusNode: _addressFocusNode,
                    canGoBack: controller.activeTab?.canGoBack ?? false,
                    canGoForward: controller.activeTab?.canGoForward ?? false,
                    onSubmit: (value) {
                      controller.submitAddress(value);
                    },
                    onBack: () {
                      controller.goBack();
                    },
                    onForward: () {
                      controller.goForward();
                    },
                    onReload: () {
                      controller.reload();
                    },
                    onToggleBookmark: activeTab == null || activeTab.url.isEmpty
                        ? null
                        : () {
                            unawaited(_toggleBookmark(controller));
                          },
                    isBookmarked: controller.isActiveTabBookmarked,
                    onOpenMenu: () {
                      _scaffoldKey.currentState?.openEndDrawer();
                    },
                    onSuggestionsRequested: controller.getAddressSuggestions,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              10,
              BrowserChromeMetrics.surfaceTopInset(isMacOS: isMacOS),
              10,
              10,
            ),
            child: _BrowserSurface(
              tabs: controller.tabs,
              activeTabId: controller.activeTabId,
              settings: settings,
              activeDownloads: controller.activeDownloads,
              canRevealDownloadInFolder: controller.canRevealDownloadInFolder,
              controller: controller,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalLayout(
    BuildContext context, {
    required BrowserController controller,
    required AppSettings settings,
    required bool isMacOS,
  }) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final activeTab = controller.activeTab;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10,
          BrowserChromeMetrics.headerTopInset(isMacOS: isMacOS),
          10,
          10,
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.only(
                top: BrowserChromeMetrics.verticalToolbarTopInset(
                  isMacOS: isMacOS,
                ),
              ),
              child: BrowserToolbar(
                addressController: _addressController,
                addressFocusNode: _addressFocusNode,
                canGoBack: controller.activeTab?.canGoBack ?? false,
                canGoForward: controller.activeTab?.canGoForward ?? false,
                onSubmit: (value) {
                  controller.submitAddress(value);
                },
                onBack: () {
                  controller.goBack();
                },
                onForward: () {
                  controller.goForward();
                },
                onReload: () {
                  controller.reload();
                },
                onToggleBookmark: activeTab == null || activeTab.url.isEmpty
                    ? null
                    : () {
                        unawaited(_toggleBookmark(controller));
                      },
                isBookmarked: controller.isActiveTabBookmarked,
                onOpenMenu: () {
                  _scaffoldKey.currentState?.openEndDrawer();
                },
                onSuggestionsRequested: controller.getAddressSuggestions,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                children: [
                  TabStrip(
                    tabs: controller.tabs,
                    activeTabId: controller.activeTabId,
                    leadingInset: 0,
                    vertical: true,
                    newTabLabel: l10n.newTab,
                    onAddTab: () {
                      controller.openNewTab(makeActive: true);
                    },
                    onCloseTab: (tabId) {
                      _closeTab(controller, tabId);
                    },
                    onSelectTab: (tabId) {
                      controller.setActiveTab(tabId);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.46,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: _BrowserSurface(
                          tabs: controller.tabs,
                          activeTabId: controller.activeTabId,
                          settings: settings,
                          activeDownloads: controller.activeDownloads,
                          canRevealDownloadInFolder:
                              controller.canRevealDownloadInFolder,
                          controller: controller,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _chromeFocusNode.dispose();
    _addressController.dispose();
    _addressFocusNode.dispose();
    super.dispose();
  }
}

class _CommandBarCommandDefinition {
  const _CommandBarCommandDefinition({
    required this.id,
    required this.title,
    required this.icon,
    required this.keywords,
    this.subtitle,
  });

  final String id;
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<String> keywords;
}

class _ScoredCommandBarEntry {
  const _ScoredCommandBarEntry({
    required this.score,
    required this.entry,
  });

  final int score;
  final FubukiCommandBarEntry entry;
}

class _BrowserSurface extends StatelessWidget {
  const _BrowserSurface({
    required this.tabs,
    required this.activeTabId,
    required this.settings,
    required this.activeDownloads,
    required this.canRevealDownloadInFolder,
    required this.controller,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;
  final List<BrowserDownload> activeDownloads;
  final bool canRevealDownloadInFolder;
  final BrowserController controller;

  @override
  Widget build(BuildContext context) {
    return BrowserSurface(
      tabs: tabs,
      activeTabId: activeTabId,
      settings: settings,
      activeDownloads: activeDownloads,
      canRevealDownloadInFolder: canRevealDownloadInFolder,
      onSearch: controller.submitAddress,
      onReload: controller.reload,
      onHome: controller.openSettingsHome,
      onRevealDownloadInFolder: controller.revealDownloadInFolder,
      onDismissDownload: controller.dismissDownload,
      history: controller.history,
      bookmarks: controller.bookmarks,
      engineViewBuilder: controller.buildEngineView,
    );
  }
}
