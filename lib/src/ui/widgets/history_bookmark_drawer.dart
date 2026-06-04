import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';

class HistoryBookmarkDrawer extends StatelessWidget {
  const HistoryBookmarkDrawer({
    super.key,
    required this.onOpenSettings,
    required this.onOpenVersion,
  });

  final Future<void> Function() onOpenSettings;
  final Future<void> Function() onOpenVersion;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final format = DateFormat('yyyy-MM-dd HH:mm');
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            DrawerHeader(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Library',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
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
                  ListView.builder(
                    itemCount: controller.bookmarks.length,
                    itemBuilder: (context, index) {
                      final item = controller.bookmarks[index];
                      return ListTile(
                        title: Text(item.title),
                        subtitle: Text(
                            '${item.url}\n${format.format(item.createdAt)}'),
                        isThreeLine: true,
                        onTap: () async {
                          Navigator.of(context).pop();
                          await controller.submitAddress(item.url);
                        },
                      );
                    },
                  ),
                  ListView.builder(
                    itemCount: controller.history.length,
                    itemBuilder: (context, index) {
                      final item = controller.history[index];
                      return ListTile(
                        title: Text(item.title),
                        subtitle: Text(
                            '${item.url}\n${format.format(item.accessedAt)}'),
                        isThreeLine: true,
                        onTap: () async {
                          Navigator.of(context).pop();
                          await controller.submitAddress(item.url);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: onOpenSettings,
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('Version'),
              subtitle: Text(
                'Current build and runtime details',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              onTap: onOpenVersion,
            ),
          ],
        ),
      ),
    );
  }
}
