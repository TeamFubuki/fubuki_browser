import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../localization/app_localizations.dart';

class HistoryBookmarkDrawer extends StatelessWidget {
  const HistoryBookmarkDrawer({
    super.key,
    required this.onOpenSettings,
  });

  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final l10n = AppLocalizations.of(context);
    final format = DateFormat(
      'yyyy-MM-dd HH:mm',
      l10n.isJapanese ? 'ja' : 'en',
    );
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      backgroundColor: colorScheme.surfaceContainerLow,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            DrawerHeader(
              margin: EdgeInsets.zero,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  l10n.library,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            TabBar(
              tabs: [
                Tab(text: l10n.bookmarks),
                Tab(text: l10n.history),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  controller.bookmarks.isEmpty
                      ? Center(
                          child: Text(
                            l10n.isJapanese
                                ? '保存済みブックマークはありません'
                                : 'No saved bookmarks yet.',
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
                          itemCount: controller.bookmarks.length,
                          itemBuilder: (context, index) {
                            final item = controller.bookmarks[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                tileColor:
                                    colorScheme.surface.withValues(alpha: 0.7),
                                title: Text(item.title),
                                subtitle: Text(
                                  '${item.url}\n${format.format(item.createdAt)}',
                                ),
                                isThreeLine: true,
                                onTap: () async {
                                  Navigator.of(context).pop();
                                  await controller.submitAddress(item.url);
                                },
                                trailing: IconButton(
                                  tooltip: l10n.delete,
                                  icon:
                                      const Icon(Icons.delete_outline_rounded),
                                  onPressed: () async {
                                    await controller.removeBookmarkByUrl(
                                      item.url,
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                  ListView.builder(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
                    itemCount: controller.history.length,
                    itemBuilder: (context, index) {
                      final item = controller.history[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          tileColor: colorScheme.surface.withValues(alpha: 0.7),
                          title: Text(item.title),
                          subtitle: Text(
                              '${item.url}\n${format.format(item.accessedAt)}'),
                          isThreeLine: true,
                          onTap: () async {
                            Navigator.of(context).pop();
                            await controller.submitAddress(item.url);
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settings),
              onTap: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}
