import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';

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
          ],
        ),
      ),
    );
  }
}
