import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/models/app_settings.dart';
import '../../core/models/bookmark.dart';
import '../../core/models/browser_download.dart';
import '../../core/models/browser_tab.dart';
import '../../core/models/history_entry.dart';
import '../localization/app_localizations.dart';
import 'new_tab_page.dart';

class BrowserSurface extends StatelessWidget {
  const BrowserSurface({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.settings,
    required this.activeDownloads,
    this.canRevealDownloadInFolder = true,
    required this.onSearch,
    required this.onReload,
    required this.onHome,
    required this.onRevealDownloadInFolder,
    required this.onDismissDownload,
    required this.history,
    required this.bookmarks,
    required this.engineViewBuilder,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;
  final List<BrowserDownload> activeDownloads;
  final bool canRevealDownloadInFolder;
  final ValueChanged<String> onSearch;
  final VoidCallback onReload;
  final VoidCallback onHome;
  final Future<String?> Function(String path) onRevealDownloadInFolder;
  final ValueChanged<int> onDismissDownload;
  final List<HistoryEntry> history;
  final List<Bookmark> bookmarks;
  final Widget Function(String tabId) engineViewBuilder;

  @override
  Widget build(BuildContext context) {
    final activeIndex = tabs.indexWhere((tab) => tab.id == activeTabId);
    if (activeIndex == -1) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    final activeTab = tabs[activeIndex];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: _LazyTabStack(
                tabs: tabs,
                activeTabId: activeTabId,
                settings: settings,
                onSearch: onSearch,
                onReload: onReload,
                onHome: onHome,
                history: history,
                bookmarks: bookmarks,
                engineViewBuilder: engineViewBuilder,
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
            if (activeDownloads.isNotEmpty)
              Positioned(
                right: 16,
                bottom: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final download in activeDownloads)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _DownloadStatusCard(
                          download: download,
                          canRevealDownloadInFolder: canRevealDownloadInFolder,
                          onRevealDownloadInFolder: onRevealDownloadInFolder,
                          onDismiss: () => onDismissDownload(download.id),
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
}

class _LazyTabStack extends StatefulWidget {
  const _LazyTabStack({
    required this.tabs,
    required this.activeTabId,
    required this.settings,
    required this.onSearch,
    required this.onReload,
    required this.onHome,
    required this.history,
    required this.bookmarks,
    required this.engineViewBuilder,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;
  final ValueChanged<String> onSearch;
  final VoidCallback onReload;
  final VoidCallback onHome;
  final List<HistoryEntry> history;
  final List<Bookmark> bookmarks;
  final Widget Function(String tabId) engineViewBuilder;

  @override
  State<_LazyTabStack> createState() => _LazyTabStackState();
}

class _LazyTabStackState extends State<_LazyTabStack> {
  final Map<String, Widget> _builtViews = {};

  @override
  void didUpdateWidget(covariant _LazyTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentTabIds = widget.tabs.map((t) => t.id).toSet();
    _builtViews.removeWhere((tabId, _) => !currentTabIds.contains(tabId));
    if (oldWidget.activeTabId != widget.activeTabId) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final tab in widget.tabs)
          _LazyTabView(
            key: ValueKey<String>('lazy-tab-${tab.id}'),
            isActive: tab.id == widget.activeTabId,
            tab: tab,
            settings: widget.settings,
            onSearch: widget.onSearch,
            onReload: widget.onReload,
            onHome: widget.onHome,
            history: widget.history,
            bookmarks: widget.bookmarks,
            engineViewBuilder: widget.engineViewBuilder,
            builtViews: _builtViews,
          ),
      ],
    );
  }
}

class _LazyTabView extends StatelessWidget {
  const _LazyTabView({
    super.key,
    required this.isActive,
    required this.tab,
    required this.settings,
    required this.onSearch,
    required this.onReload,
    required this.onHome,
    required this.history,
    required this.bookmarks,
    required this.engineViewBuilder,
    required this.builtViews,
  });

  final bool isActive;
  final BrowserTab tab;
  final AppSettings settings;
  final ValueChanged<String> onSearch;
  final VoidCallback onReload;
  final VoidCallback onHome;
  final List<HistoryEntry> history;
  final List<Bookmark> bookmarks;
  final Widget Function(String tabId) engineViewBuilder;
  final Map<String, Widget> builtViews;

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (tab.showNewTabPage) {
      content = NewTabPage(
        settings: settings,
        onSearch: onSearch,
        history: history,
        bookmarks: bookmarks,
      );
    } else if (tab.errorText != null) {
      content = BrowserErrorView(
        tab: tab,
        onReload: onReload,
        onHome: onHome,
      );
    } else {
      content = builtViews.putIfAbsent(
        tab.id,
        () => engineViewBuilder(tab.id),
      );
    }

    return Offstage(
      offstage: !isActive,
      child: IgnorePointer(
        ignoring: !isActive,
        child: AnimatedOpacity(
          opacity: isActive ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 150),
          child: content,
        ),
      ),
    );
  }
}

class _DownloadStatusCard extends StatefulWidget {
  const _DownloadStatusCard({
    required this.download,
    required this.canRevealDownloadInFolder,
    required this.onRevealDownloadInFolder,
    required this.onDismiss,
  });

  final BrowserDownload download;
  final bool canRevealDownloadInFolder;
  final Future<String?> Function(String path) onRevealDownloadInFolder;
  final VoidCallback onDismiss;

  @override
  State<_DownloadStatusCard> createState() => _DownloadStatusCardState();
}

class _DownloadStatusCardState extends State<_DownloadStatusCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.download.status == BrowserDownloadStatus.inProgress) {
      _animationController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _DownloadStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.download.status == BrowserDownloadStatus.inProgress) {
      if (!_animationController.isAnimating) {
        _animationController.repeat(reverse: true);
      }
    } else {
      _animationController
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final download = widget.download;
    final progress = download.progress?.clamp(0.0, 1.0);
    final statusText = switch (download.status) {
      BrowserDownloadStatus.inProgress => l10n.downloadInProgress,
      BrowserDownloadStatus.completed => l10n.downloadCompleted,
      BrowserDownloadStatus.failed => l10n.downloadFailed,
      BrowserDownloadStatus.canceled => l10n.downloadCanceled,
    };
    final canReveal =
        download.fullPath != null && download.fullPath!.trim().isNotEmpty;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _AnimatedDownloadIcon(
                    status: download.status,
                    color: _statusColor(colorScheme, download.status),
                    animation: _animationController,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      statusText,
                      style: theme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (download.status != BrowserDownloadStatus.inProgress)
                    IconButton(
                      onPressed: widget.onDismiss,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      tooltip:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                download.fileName.isEmpty
                    ? l10n.downloadUnknownFile
                    : download.fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _detailText(l10n),
                style: theme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (canReveal) ...[
                const SizedBox(height: 12),
                if (widget.canRevealDownloadInFolder)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        unawaited(
                          _revealDownload(context, download.fullPath!),
                        );
                      },
                      icon: const Icon(Icons.folder_open_rounded),
                      label: Text(l10n.openDownloadFolder),
                    ),
                  )
                else
                  Text(
                    l10n.downloadOpenFolderUnsupported,
                    style: theme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _detailText(AppLocalizations l10n) {
    final download = widget.download;
    final received = download.receivedBytes;
    final total = download.totalBytes;
    if (received != null && total != null && total > 0) {
      return '${_formatBytes(received)} / ${_formatBytes(total)}';
    }
    if (received != null && received > 0) {
      return _formatBytes(received);
    }
    if (download.status == BrowserDownloadStatus.inProgress) {
      return progressKnown
          ? l10n.downloadPreparing
          : l10n.downloadProgressUnknown;
    }
    if (download.message != null && download.message!.trim().isNotEmpty) {
      return download.message!;
    }
    return download.fullPath ?? '';
  }

  Future<void> _revealDownload(BuildContext context, String path) async {
    final errorCode = await widget.onRevealDownloadInFolder(path);
    if (!context.mounted || errorCode == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final message = switch (errorCode) {
      'unsupported' => l10n.downloadOpenFolderUnsupported,
      _ => l10n.downloadOpenFolderFailed,
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool get progressKnown =>
      widget.download.receivedBytes != null ||
      widget.download.totalBytes != null;

  String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex += 1;
    }
    final pattern = value >= 100 || unitIndex == 0 ? '0' : '0.0';
    return '${NumberFormat(pattern).format(value)} ${units[unitIndex]}';
  }

  Color _statusColor(ColorScheme colorScheme, BrowserDownloadStatus status) {
    return switch (status) {
      BrowserDownloadStatus.inProgress => colorScheme.primary,
      BrowserDownloadStatus.completed => Colors.green.shade700,
      BrowserDownloadStatus.failed => colorScheme.error,
      BrowserDownloadStatus.canceled => colorScheme.onSurfaceVariant,
    };
  }
}

class _AnimatedDownloadIcon extends StatelessWidget {
  const _AnimatedDownloadIcon({
    required this.status,
    required this.color,
    required this.animation,
  });

  final BrowserDownloadStatus status;
  final Color color;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final icon = switch (status) {
      BrowserDownloadStatus.inProgress => Icons.downloading_rounded,
      BrowserDownloadStatus.completed => Icons.task_alt_rounded,
      BrowserDownloadStatus.failed => Icons.error_outline_rounded,
      BrowserDownloadStatus.canceled => Icons.remove_circle_outline_rounded,
    };

    if (status != BrowserDownloadStatus.inProgress) {
      return Icon(icon, size: 20, color: color);
    }

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(animation.value);
        return SizedBox(
          width: 22,
          height: 22,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.88 + (t * 0.28),
                child: Opacity(
                  opacity: 0.16 + ((1 - t) * 0.18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(width: 22, height: 22),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, (0.5 - t) * 2),
                child: child,
              ),
            ],
          ),
        );
      },
      child: Icon(icon, size: 18, color: color),
    );
  }
}

class BrowserSurfaceContent extends StatelessWidget {
  const BrowserSurfaceContent({
    super.key,
    required this.tab,
    required this.settings,
    required this.onSearch,
    required this.onReload,
    required this.onHome,
    required this.history,
    required this.bookmarks,
    required this.child,
  });

  final BrowserTab tab;
  final AppSettings settings;
  final ValueChanged<String> onSearch;
  final VoidCallback onReload;
  final VoidCallback onHome;
  final List<HistoryEntry> history;
  final List<Bookmark> bookmarks;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (tab.showNewTabPage) {
      return NewTabPage(
        settings: settings,
        onSearch: onSearch,
        history: history,
        bookmarks: bookmarks,
      );
    }

    if (tab.errorText != null) {
      return BrowserErrorView(
        tab: tab,
        onReload: onReload,
        onHome: onHome,
      );
    }

    return child;
  }
}

class BrowserErrorView extends StatelessWidget {
  const BrowserErrorView({
    super.key,
    required this.tab,
    required this.onReload,
    required this.onHome,
  });

  final BrowserTab tab;
  final VoidCallback onReload;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final failedUrl = (tab.failedUrl ?? tab.url).trim();
    final theme = Theme.of(context).textTheme;

    return ColoredBox(
      color: colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.82),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.pageLoadFailed,
                            style: theme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tab.errorText!,
                      style: theme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (failedUrl.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SelectableText(
                        failedUrl,
                        style: theme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                    if (tab.errorCode != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.errorCode(tab.errorCode!),
                        style: theme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      l10n.tryAnotherAddress,
                      style: theme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: onReload,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(l10n.reload),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: onHome,
                          icon: const Icon(Icons.home_rounded),
                          label: Text(l10n.goHome),
                        ),
                        OutlinedButton.icon(
                          onPressed: failedUrl.isEmpty
                              ? null
                              : () {
                                  Clipboard.setData(
                                    ClipboardData(text: failedUrl),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(l10n.urlCopied)),
                                  );
                                },
                          icon: const Icon(Icons.copy_rounded),
                          label: Text(l10n.copyUrl),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
