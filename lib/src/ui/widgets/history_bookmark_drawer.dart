import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../screens/settings_screen.dart';

class HistoryBookmarkDrawer extends StatelessWidget {
  const HistoryBookmarkDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final format = DateFormat('yyyy-MM-dd HH:mm');

    return Drawer(
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const DrawerHeader(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Library',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Bookmarks'),
                Tab(text: 'History'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _BookmarksTab(
                    controller: controller,
                    format: format,
                  ),
                  _HistoryTab(
                    controller: controller,
                    format: format,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.developer_mode_rounded),
              title: const Text('Open DevTools'),
              onTap: () async {
                Navigator.of(context).pop();
                await controller.openDevTools();
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: const Text('Settings'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _BookmarksTab extends StatelessWidget {
  const _BookmarksTab({
    required this.controller,
    required this.format,
  });

  final BrowserController controller;
  final DateFormat format;

  @override
  Widget build(BuildContext context) {
    if (controller.bookmarks.isEmpty) {
      return const _EmptyState(
        title: 'No bookmarks yet',
        description: 'Tap the star in the toolbar to save a page.',
      );
    }
    return ListView.builder(
      itemCount: controller.bookmarks.length,
      itemBuilder: (context, index) {
        final item = controller.bookmarks[index];
        return ListTile(
          title: Text(item.title),
          subtitle: Text('${item.url}\n${format.format(item.createdAt)}'),
          isThreeLine: true,
          onTap: () async {
            Navigator.of(context).pop();
            await controller.submitAddress(item.url);
          },
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({
    required this.controller,
    required this.format,
  });

  final BrowserController controller;
  final DateFormat format;

  @override
  Widget build(BuildContext context) {
    if (controller.history.isEmpty) {
      return const _EmptyState(
        title: 'No history yet',
        description: 'Visited pages will appear here after they finish loading.',
      );
    }
    return ListView.builder(
      itemCount: controller.history.length,
      itemBuilder: (context, index) {
        final item = controller.history[index];
        return ListTile(
          title: Text(item.title),
          subtitle: Text('${item.url}\n${format.format(item.accessedAt)}'),
          isThreeLine: true,
          onTap: () async {
            Navigator.of(context).pop();
            await controller.submitAddress(item.url);
          },
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F2937),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFF64748B),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
