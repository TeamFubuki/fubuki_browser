import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/bookmark.dart';
import '../../core/models/history_entry.dart';
import '../../core/services/library_search_filter.dart';
import '../localization/app_localizations.dart';

class HistoryBookmarkDrawer extends StatelessWidget {
  const HistoryBookmarkDrawer({
    super.key,
    required this.onOpenSettings,
  });

  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
            const Expanded(
              child: TabBarView(
                children: [
                  _BookmarkPane(),
                  _HistoryPane(),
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

class _BookmarkPane extends StatefulWidget {
  const _BookmarkPane();

  @override
  State<_BookmarkPane> createState() => _BookmarkPaneState();
}

class _BookmarkPaneState extends State<_BookmarkPane> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final l10n = AppLocalizations.of(context);
    final format =
        DateFormat('yyyy-MM-dd HH:mm', l10n.isJapanese ? 'ja' : 'en');
    final query = _searchController.text.trim().toLowerCase();
    final bookmarks = controller.bookmarks.where((item) {
      return LibrarySearchFilter.matches(
        title: item.title,
        url: item.url,
        query: query,
      );
    }).toList();

    return Column(
      children: [
        _SearchBox(
          controller: _searchController,
          hintText: l10n.searchBookmarks,
          onChanged: (_) => setState(() {}),
        ),
        Expanded(
          child: _EmptyAwareList(
            isSourceEmpty: controller.bookmarks.isEmpty,
            isFilteredEmpty: bookmarks.isEmpty,
            emptyText: l10n.noBookmarks,
            noResultsText: l10n.noSearchResults,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 16),
              itemCount: bookmarks.length,
              itemBuilder: (context, index) {
                final item = bookmarks[index];
                return _LibraryTile(
                  title: item.title,
                  url: item.url,
                  date: format.format(item.createdAt),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await controller.submitAddress(item.url);
                  },
                  trailing: PopupMenuButton<_BookmarkAction>(
                    tooltip: l10n.menu,
                    onSelected: (action) async {
                      switch (action) {
                        case _BookmarkAction.edit:
                          await _editBookmark(context, controller, item);
                        case _BookmarkAction.delete:
                          await _deleteBookmark(context, controller, item);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _BookmarkAction.edit,
                        child: Text(l10n.edit),
                      ),
                      PopupMenuItem(
                        value: _BookmarkAction.delete,
                        child: Text(l10n.delete),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _editBookmark(
    BuildContext context,
    BrowserController controller,
    Bookmark bookmark,
  ) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: bookmark.title);
    final nextTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.editBookmark),
        content: TextField(
          controller: titleController,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.bookmarkTitle),
          onSubmitted: (value) {
            Navigator.of(context).pop(value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(titleController.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    titleController.dispose();
    if (nextTitle == null || !context.mounted) {
      return;
    }
    await controller.renameBookmark(bookmark.id, nextTitle);
  }

  Future<void> _deleteBookmark(
    BuildContext context,
    BrowserController controller,
    Bookmark bookmark,
  ) async {
    final l10n = AppLocalizations.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteBookmarkQuestion),
        content: Text(bookmark.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await controller.deleteBookmark(bookmark.id);
    }
  }
}

class _HistoryPane extends StatefulWidget {
  const _HistoryPane();

  @override
  State<_HistoryPane> createState() => _HistoryPaneState();
}

class _HistoryPaneState extends State<_HistoryPane> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final l10n = AppLocalizations.of(context);
    final format =
        DateFormat('yyyy-MM-dd HH:mm', l10n.isJapanese ? 'ja' : 'en');
    final query = _searchController.text.trim().toLowerCase();
    final history = controller.history.where((item) {
      return LibrarySearchFilter.matches(
        title: item.title,
        url: item.url,
        query: query,
      );
    }).toList();

    return Column(
      children: [
        _SearchBox(
          controller: _searchController,
          hintText: l10n.searchHistory,
          onChanged: (_) => setState(() {}),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: controller.history.isEmpty
                  ? null
                  : () async {
                      final shouldDelete = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(l10n.clearHistoryQuestion),
                          content: Text(l10n.clearHistoryDescription),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: Text(l10n.cancel),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: Text(l10n.clear),
                            ),
                          ],
                        ),
                      );
                      if (shouldDelete == true) {
                        await controller.clearHistory();
                      }
                    },
              icon: const Icon(Icons.delete_sweep_rounded),
              label: Text(l10n.clearHistory),
            ),
          ),
        ),
        Expanded(
          child: _EmptyAwareList(
            isSourceEmpty: controller.history.isEmpty,
            isFilteredEmpty: history.isEmpty,
            emptyText: l10n.noHistory,
            noResultsText: l10n.noSearchResults,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return _LibraryTile(
                  title: item.title,
                  url: item.url,
                  date: format.format(item.accessedAt),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await controller.submitAddress(item.url);
                  },
                  trailing: IconButton(
                    tooltip: l10n.delete,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () async {
                      await _deleteHistory(context, controller, item);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteHistory(
    BuildContext context,
    BrowserController controller,
    HistoryEntry entry,
  ) async {
    final l10n = AppLocalizations.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteHistoryQuestion),
        content: Text(entry.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await controller.deleteHistoryEntry(entry.id);
    }
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _EmptyAwareList extends StatelessWidget {
  const _EmptyAwareList({
    required this.isSourceEmpty,
    required this.isFilteredEmpty,
    required this.emptyText,
    required this.noResultsText,
    required this.child,
  });

  final bool isSourceEmpty;
  final bool isFilteredEmpty;
  final String emptyText;
  final String noResultsText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isSourceEmpty || isFilteredEmpty) {
      final colorScheme = Theme.of(context).colorScheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isSourceEmpty ? emptyText : noResultsText,
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return child;
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.title,
    required this.url,
    required this.date,
    required this.onTap,
    required this.trailing,
  });

  final String title;
  final String url;
  final String date;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        tileColor: colorScheme.surface.withValues(alpha: 0.7),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '$url\n$date',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}

enum _BookmarkAction {
  edit,
  delete,
}
