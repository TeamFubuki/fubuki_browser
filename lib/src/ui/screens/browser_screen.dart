import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/browser_tab.dart';
import '../widgets/browser_toolbar.dart';
import '../widgets/history_bookmark_drawer.dart';
import '../widgets/new_tab_page.dart';
import '../widgets/tab_strip.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final TextEditingController _addressController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const double _macOsTitleBarTopInset = 28;
  static const double _macOsTrafficLightsInset = 88;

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

    final topInset = Platform.isMacOS ? _macOsTitleBarTopInset : 0.0;
    final leadingInset = Platform.isMacOS ? _macOsTrafficLightsInset : 0.0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF7F8FA),
      endDrawer: const HistoryBookmarkDrawer(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              SizedBox(height: topInset),
              TabStrip(
                tabs: controller.tabs,
                activeTabId: controller.activeTabId,
                leadingInset: leadingInset,
                onAddTab: () {
                  controller.openNewTab(makeActive: true);
                },
                onCloseTab: (tabId) {
                  controller.closeTab(tabId);
                },
                onSelectTab: (tabId) {
                  controller.setActiveTab(tabId);
                },
                onOpenMenu: () => _scaffoldKey.currentState?.openEndDrawer(),
              ),
              const SizedBox(height: 8),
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
              Expanded(
                child: _BrowserSurface(activeTab: activeTab),
              ),
            ],
          ),
        ),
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
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 2),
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
