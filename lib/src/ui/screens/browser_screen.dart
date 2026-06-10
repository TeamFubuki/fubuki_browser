import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/origin_permission_decision.dart';
import '../../core/models/browser_tab.dart';
import '../localization/app_localizations.dart';
import 'settings_screen.dart';
import '../widgets/browser_toolbar.dart';
import '../widgets/browser_surface.dart';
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

  void _focusAddressBar() {
    _addressFocusNode.requestFocus();
    _addressController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _addressController.text.length,
    );
  }

  void _closeTab(BrowserController controller, String tabId,
      {required String source}) {
    debugPrint(
      '[BrowserScreen] closeTab source=$source tab=$tabId active=${controller.activeTabId}',
    );
    unawaited(controller.closeTab(tabId));
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted) {
      return false;
    }

    final controller = context.read<BrowserController>();
    if (controller.isActiveEngineFocused && !_addressFocusNode.hasFocus) {
      return false;
    }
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
      case BrowserShortcutAction.newTab:
        controller.openNewTab(makeActive: true);
        return;
      case BrowserShortcutAction.closeTab:
        final activeId = controller.activeTabId;
        if (activeId != null) {
          _closeTab(controller, activeId, source: 'shortcut');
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
    final activePermissionPrompt = controller.activePermissionPrompt;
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
      ),
      body: Focus(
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
                activePermissionPrompt: activePermissionPrompt,
              )
            : _buildHorizontalLayout(
                context,
                controller: controller,
                settings: settings,
                isMacOS: isMacOS,
                activePermissionPrompt: activePermissionPrompt,
              ),
      ),
    );
  }

  Widget _buildHorizontalLayout(
    BuildContext context, {
    required BrowserController controller,
    required AppSettings settings,
    required bool isMacOS,
    required PendingPermissionPromptView? activePermissionPrompt,
  }) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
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
                    _closeTab(controller, tabId,
                        source: 'horizontal-tab-strip');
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
              controller: controller,
              permissionPrompt: activePermissionPrompt,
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
    required PendingPermissionPromptView? activePermissionPrompt,
  }) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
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
                      _closeTab(controller, tabId,
                          source: 'vertical-tab-strip');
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
                          controller: controller,
                          permissionPrompt: activePermissionPrompt,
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
    _chromeFocusNode.dispose();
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
    required this.controller,
    required this.permissionPrompt,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;
  final BrowserController controller;
  final PendingPermissionPromptView? permissionPrompt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (permissionPrompt != null) ...[
          _PointerLockPermissionBanner(
            prompt: permissionPrompt!,
            onRespond: ({required bool allow, required bool remember}) {
              return controller.respondToActivePermissionPrompt(
                allow: allow,
                remember: remember,
              );
            },
          ),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: BrowserSurface(
            tabs: tabs,
            activeTabId: activeTabId,
            settings: settings,
            onSearch: controller.submitAddress,
            engineViewBuilder: controller.buildEngineView,
          ),
        ),
      ],
    );
  }
}

class _PointerLockPermissionBanner extends StatefulWidget {
  const _PointerLockPermissionBanner({
    required this.prompt,
    required this.onRespond,
  });

  final PendingPermissionPromptView prompt;
  final Future<void> Function({
    required bool allow,
    required bool remember,
  }) onRespond;

  @override
  State<_PointerLockPermissionBanner> createState() =>
      _PointerLockPermissionBannerState();
}

class _PointerLockPermissionBannerState
    extends State<_PointerLockPermissionBanner> {
  bool _rememberDecision = true;
  bool _submitting = false;

  @override
  void didUpdateWidget(covariant _PointerLockPermissionBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prompt.promptId != widget.prompt.promptId) {
      _rememberDecision = true;
      _submitting = false;
    }
  }

  Future<void> _respond(bool allow) async {
    if (_submitting) {
      return;
    }
    setState(() {
      _submitting = true;
    });
    await widget.onRespond(allow: allow, remember: _rememberDecision);
    if (!mounted) {
      return;
    }
    setState(() {
      _submitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final label = switch (widget.prompt.permission) {
      BrowserPermission.pointerLock => 'lock your pointer',
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.videogame_asset_rounded,
              color: colorScheme.primary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.prompt.displayHost} wants to $label.',
                    style: theme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberDecision,
                        onChanged: _submitting
                            ? null
                            : (value) {
                                setState(() {
                                  _rememberDecision = value ?? true;
                                });
                              },
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Remember this decision for this origin.',
                          style: theme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            TextButton(
              onPressed: _submitting ? null : () => _respond(false),
              child: const Text('Block'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _submitting ? null : () => _respond(true),
              child: const Text('Allow'),
            ),
          ],
        ),
      ),
    );
  }
}
