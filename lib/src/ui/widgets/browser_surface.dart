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
    required this.activeDownload,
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
  final BrowserDownload? activeDownload;
  final ValueChanged<String> onSearch;
  final VoidCallback onReload;
  final VoidCallback onHome;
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
              child: IndexedStack(
                index: activeIndex,
                sizing: StackFit.expand,
                children: [
                  for (final tab in tabs)
                    BrowserSurfaceContent(
                      key: ValueKey<String>('surface-tab-${tab.id}'),
                      tab: tab,
                      settings: settings,
                      onSearch: onSearch,
                      onReload: onReload,
                      onHome: onHome,
                      history: history,
                      bookmarks: bookmarks,
                      child: engineViewBuilder(tab.id),
                    ),
                ],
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
            if (activeDownload != null)
              Positioned(
                right: 16,
                bottom: 16,
                child: _DownloadStatusCard(download: activeDownload!),
              ),
          ],
        ),
      ),
    );
  }
}

class _DownloadStatusCard extends StatelessWidget {
  const _DownloadStatusCard({required this.download});

  final BrowserDownload download;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final progress = download.progress?.clamp(0.0, 1.0);
    final statusText = switch (download.status) {
      BrowserDownloadStatus.inProgress => l10n.downloadInProgress,
      BrowserDownloadStatus.completed => l10n.downloadCompleted,
      BrowserDownloadStatus.failed => l10n.downloadFailed,
      BrowserDownloadStatus.canceled => l10n.downloadCanceled,
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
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
                  Icon(
                    _statusIcon(download.status),
                    size: 18,
                    color: _statusColor(colorScheme, download.status),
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
              LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(height: 8),
              Text(
                _detailText(l10n),
                style: theme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _detailText(AppLocalizations l10n) {
    final received = download.receivedBytes;
    final total = download.totalBytes;
    if (received != null && total != null && total > 0) {
      return '${_formatBytes(received)} / ${_formatBytes(total)}';
    }
    if (received != null && received > 0) {
      return _formatBytes(received);
    }
    if (download.status == BrowserDownloadStatus.inProgress) {
      return l10n.downloadPreparing;
    }
    return download.fullPath ?? '';
  }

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

  IconData _statusIcon(BrowserDownloadStatus status) {
    return switch (status) {
      BrowserDownloadStatus.inProgress => Icons.downloading_rounded,
      BrowserDownloadStatus.completed => Icons.task_alt_rounded,
      BrowserDownloadStatus.failed => Icons.error_outline_rounded,
      BrowserDownloadStatus.canceled => Icons.remove_circle_outline_rounded,
    };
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
