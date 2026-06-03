import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/browser_tab.dart';
import '../widgets/browser_toolbar.dart';
import '../widgets/history_bookmark_drawer.dart';
import '../widgets/new_tab_page.dart';
import '../widgets/tab_strip.dart';

class BrowserChromeMetrics {
  const BrowserChromeMetrics._();

  static const double macOsTitleBarTopInset = 10;
  static const double macOsTrafficLightsInset = 84;
  static const double macOsSurfaceTopInset = 6;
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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final activeTab = controller.activeTab;
    if (activeTab != null && _addressController.text != activeTab.url) {
      _addressController.text = activeTab.url;
      _addressController.selection = TextSelection.collapsed(
        offset: _addressController.text.length,
      );
    }

    final isMacOS = Platform.isMacOS;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFEFF2F6),
      endDrawer: const HistoryBookmarkDrawer(),
      body: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color:
                  isMacOS ? const Color(0xFFDCE3EC) : const Color(0xFFF8FAFC),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x120F172A),
                  blurRadius: 18,
                  offset: Offset(0, 4),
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
                    onAddTab: () {
                      controller.openNewTab(makeActive: true);
                    },
                    onCloseTab: (tabId) {
                      controller.closeTab(tabId);
                    },
                    onSelectTab: (tabId) {
                      controller.setActiveTab(tabId);
                    },
                    onOpenMenu: () =>
                        _scaffoldKey.currentState?.openEndDrawer(),
                  ),
                  SizedBox(height: isMacOS ? 6 : 10),
                  BrowserToolbar(
                    addressController: _addressController,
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
              child: _BrowserSurface(activeTab: activeTab),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }
}

class _BrowserSurface extends StatelessWidget {
  const _BrowserSurface({required this.activeTab});

  final BrowserTab? activeTab;

  @override
  Widget build(BuildContext context) {
    if (activeTab == null) {
      return const SizedBox.shrink();
    }
    final controller = context.read<BrowserController>();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD5DBE5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: activeTab!.showNewTabPage
                  ? NewTabPage(
                      onSearch: (value) {
                        context.read<BrowserController>().submitAddress(value);
                      },
                    )
                  : controller.buildEngineView(activeTab!.id),
            ),
            if (activeTab!.isLoading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: Color(0xFFE8EAED),
                  color: Color(0xFF1A73E8),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
