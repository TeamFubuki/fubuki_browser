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

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      endDrawer: const HistoryBookmarkDrawer(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              TabStrip(
                tabs: controller.tabs,
                activeTabId: controller.activeTabId,
                onAddTab: () {
                  controller.openNewTab(makeActive: true);
                },
                onSelectTab: (tabId) {
                  controller.setActiveTab(tabId);
                },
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
                onOpenMenu: () => _scaffoldKey.currentState?.openEndDrawer(),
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
        border: Border.all(color: const Color(0xFF111827), width: 1.2),
      ),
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
                backgroundColor: Color(0xFFE5E7EB),
                color: Color(0xFF111827),
              ),
            ),
        ],
      ),
    );
  }
}
