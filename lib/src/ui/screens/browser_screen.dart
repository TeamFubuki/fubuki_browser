import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/browser_tab.dart';
import '../localization/app_localizations.dart';
import 'settings_screen.dart';
import 'version_screen.dart';
import '../widgets/browser_toolbar.dart';
import '../widgets/history_bookmark_drawer.dart';
import '../widgets/new_tab_page.dart';
import '../widgets/tab_strip.dart';

class BrowserChromeMetrics {
  const BrowserChromeMetrics._();

  static const double macOsTitleBarTopInset = 4;
  static const double macOsTrafficLightsInset = 0;
  static const double macOsSurfaceTopInset = 10;
  static const double defaultHeaderTopInset = 4;
  static const double defaultSurfaceTopInset = 10;

  static double headerTopInset({required bool isMacOS}) {
    return isMacOS ? macOsTitleBarTopInset : defaultHeaderTopInset;
  }

  static double leadingInset({required bool isMacOS}) {
    return isMacOS ? macOsTrafficLightsInset : 0.0;
  }

  static double surfaceTopInset({required bool isMacOS}) {
    return isMacOS ? macOsSurfaceTopInset : defaultSurfaceTopInset;
  }
}

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final TextEditingController _addressController = TextEditingController();
  final FocusNode _addressFocusNode = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  Future<void> _openSettings() async {
    _scaffoldKey.currentState?.closeEndDrawer();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _openVersion() async {
    _scaffoldKey.currentState?.closeEndDrawer();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const VersionScreen()),
    );
  }

  void _focusAddressBar() {
    _addressFocusNode.requestFocus();
    _addressController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _addressController.text.length,
    );
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted) {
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
      _runShortcutAction(action, controller);
      return true;
    }

    return false;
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
      case BrowserShortcutAction.newTab:
        controller.openNewTab(makeActive: true);
        return;
      case BrowserShortcutAction.closeTab:
        final activeId = controller.activeTabId;
        if (activeId != null) {
          controller.closeTab(activeId);
        }
        return;
      case BrowserShortcutAction.focusAddressBar:
        _focusAddressBar();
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
    final activeTab = controller.activeTab;
    final settings = controller.settings ?? AppSettings.defaults();
    if (activeTab != null && _addressController.text != activeTab.url) {
      _addressController.text = activeTab.url;
      _addressController.selection = TextSelection.collapsed(
        offset: _addressController.text.length,
      );
    }

    final isMacOS = Platform.isMacOS;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: colorScheme.surfaceContainerLowest,
      endDrawer: HistoryBookmarkDrawer(
        onOpenSettings: _openSettings,
        onOpenVersion: _openVersion,
      ),
      body: settings.useVerticalTabs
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
  }

  Widget _buildHorizontalLayout(
    BuildContext context, {
    required BrowserController controller,
    required AppSettings settings,
    required bool isMacOS,
  }) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: isMacOS
                ? colorScheme.surfaceContainerHigh
                : colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              BrowserChromeMetrics.headerTopInset(isMacOS: isMacOS),
              12,
              8,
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
                    controller.closeTab(tabId);
                  },
                  onSelectTab: (tabId) {
                    controller.setActiveTab(tabId);
                  },
                ),
                SizedBox(height: isMacOS ? 6 : 10),
                BrowserToolbar(
                  addressController: _addressController,
                  addressFocusNode: _addressFocusNode,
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
                  onOpenMenu: () {
                    _scaffoldKey.currentState?.openEndDrawer();
                  },
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              BrowserChromeMetrics.surfaceTopInset(isMacOS: isMacOS),
              12,
              12,
            ),
            child: _BrowserSurface(
              tabs: controller.tabs,
              activeTabId: controller.activeTabId,
              settings: settings,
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          BrowserChromeMetrics.headerTopInset(isMacOS: isMacOS),
          12,
          12,
        ),
        child: Column(
          children: [
            BrowserToolbar(
              addressController: _addressController,
              addressFocusNode: _addressFocusNode,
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
              onOpenMenu: () {
                _scaffoldKey.currentState?.openEndDrawer();
              },
            ),
            const SizedBox(height: 10),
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
                      controller.closeTab(tabId);
                    },
                    onSelectTab: (tabId) {
                      controller.setActiveTab(tabId);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _BrowserSurface(
                          tabs: controller.tabs,
                          activeTabId: controller.activeTabId,
                          settings: settings,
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
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _addressController.dispose();
    _addressFocusNode.dispose();
    super.dispose();
  }
}

class _BrowserSurface extends StatelessWidget {
  const _BrowserSurface({
    required this.tabs,
    required this.activeTabId,
    required this.settings,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final activeIndex = tabs.indexWhere((tab) => tab.id == activeTabId);
    if (activeIndex == -1) {
      return const SizedBox.shrink();
    }
    final controller = context.read<BrowserController>();
    final colorScheme = Theme.of(context).colorScheme;
    final activeTab = tabs[activeIndex];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: activeIndex,
                sizing: StackFit.expand,
                children: [
                  for (final tab in tabs)
                    tab.showNewTabPage
                        ? NewTabPage(
                            key: ValueKey<String>('new-tab-${tab.id}'),
                            settings: settings,
                            onSearch: (value) {
                              context.read<BrowserController>().submitAddress(
                                    value,
                                  );
                            },
                          )
                        : KeyedSubtree(
                            key: ValueKey<String>('engine-tab-${tab.id}'),
                            child: controller.buildEngineView(tab.id),
                          ),
                ],
              ),
            ),
            if (activeTab.isLoading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: Colors.transparent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
