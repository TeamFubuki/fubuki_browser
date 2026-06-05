import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import '../../core/models/browser_tab.dart';
import '../localization/app_localizations.dart';
import 'new_tab_page.dart';

class BrowserSurface extends StatelessWidget {
  const BrowserSurface({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.settings,
    required this.engineViewBuilder,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final AppSettings settings;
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
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.82),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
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
                      onSearch: (_) {},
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
          ],
        ),
      ),
    );
  }
}

class BrowserSurfaceContent extends StatelessWidget {
  const BrowserSurfaceContent({
    super.key,
    required this.tab,
    required this.settings,
    required this.onSearch,
    required this.child,
  });

  final BrowserTab tab;
  final AppSettings settings;
  final ValueChanged<String> onSearch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (tab.showNewTabPage) {
      return NewTabPage(
        settings: settings,
        onSearch: onSearch,
      );
    }

    if (tab.errorText != null) {
      return BrowserErrorView(tab: tab);
    }

    return child;
  }
}

class BrowserErrorView extends StatelessWidget {
  const BrowserErrorView({super.key, required this.tab});

  final BrowserTab tab;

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
                borderRadius: BorderRadius.circular(18),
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
                        'Error ${tab.errorCode}',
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
