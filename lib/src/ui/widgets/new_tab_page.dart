import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import '../../core/models/bookmark.dart';
import '../../core/models/history_entry.dart';
import '../localization/app_localizations.dart';

const String _fubukiLogoAsset = 'assets/branding/Fubuki Logo.png';

class NewTabPage extends StatefulWidget {
  const NewTabPage({
    super.key,
    required this.onSearch,
    this.settings,
    this.history = const <HistoryEntry>[],
    this.bookmarks = const <Bookmark>[],
  });

  final ValueChanged<String> onSearch;
  final AppSettings? settings;
  final List<HistoryEntry> history;
  final List<Bookmark> bookmarks;

  @override
  State<NewTabPage> createState() => _NewTabPageState();
}

class _NewTabPageState extends State<NewTabPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = widget.settings ?? AppSettings.defaults();

    return ColoredBox(
      color: colorScheme.surfaceContainerLowest,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.42),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Image.asset(
                                _fubukiLogoAsset,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) {
                                  return Icon(
                                    Icons.ac_unit_rounded,
                                    color: colorScheme.primary,
                                    size: 28,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.fubukiStart,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.isJapanese
                                    ? '検索と移動だけに絞った、軽いスタート画面です。'
                                    : 'A minimal start surface for search and quick navigation.',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.search,
                      onSubmitted: widget.onSearch,
                      decoration: InputDecoration(
                        hintText: l10n.searchTheWeb,
                        filled: true,
                        fillColor: colorScheme.surfaceContainerLowest
                            .withValues(alpha: 0.9),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: IconButton(
                          onPressed: () {
                            widget.onSearch(_controller.text);
                          },
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _QuickActionChip(
                          label: settings.searchEngine.label,
                          icon: Icons.search_rounded,
                          onTap: () {
                            _focusNode.requestFocus();
                          },
                        ),
                        _QuickActionChip(
                          label: l10n.isJapanese ? '検索ホーム' : 'Search home',
                          icon: Icons.travel_explore_rounded,
                          onTap: () {
                            widget.onSearch(settings.searchEngine.homeUrl);
                          },
                        ),
                        _QuickActionChip(
                          label: l10n.isJapanese ? 'ホームを開く' : 'Open home',
                          icon: Icons.home_rounded,
                          onTap: () {
                            final url = settings.resolvedHomepageUrl;
                            if (url.isNotEmpty) {
                              widget.onSearch(url);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final useColumns = constraints.maxWidth >= 680;
                        final historySection = _StartLinkSection(
                          title: l10n.recentHistory,
                          emptyText: l10n.emptyRecentHistory,
                          icon: Icons.history_rounded,
                          items: widget.history.take(5).map((entry) {
                            return _StartLinkItem(
                              title: entry.title,
                              url: entry.url,
                              onTap: () {
                                widget.onSearch(entry.url);
                              },
                            );
                          }).toList(),
                        );
                        final bookmarkSection = _StartLinkSection(
                          title: l10n.bookmarks,
                          emptyText: l10n.emptyBookmarks,
                          icon: Icons.bookmark_border_rounded,
                          items: widget.bookmarks.take(5).map((entry) {
                            return _StartLinkItem(
                              title: entry.title,
                              url: entry.url,
                              onTap: () {
                                widget.onSearch(entry.url);
                              },
                            );
                          }).toList(),
                        );
                        if (!useColumns) {
                          return Column(
                            children: [
                              historySection,
                              const SizedBox(height: 14),
                              bookmarkSection,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: historySection),
                            const SizedBox(width: 14),
                            Expanded(child: bookmarkSection),
                          ],
                        );
                      },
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

class _StartLinkSection extends StatelessWidget {
  const _StartLinkSection({
    required this.title,
    required this.emptyText,
    required this.icon,
    required this.items,
  });

  final String title;
  final String emptyText;
  final IconData icon;
  final List<_StartLinkItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.54),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.36),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Text(
                emptyText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              )
            else
              for (final item in items) item,
          ],
        ),
      ),
    );
  }
}

class _StartLinkItem extends StatelessWidget {
  const _StartLinkItem({
    required this.title,
    required this.url,
    required this.onTap,
  });

  final String title;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: [
              Icon(
                Icons.language_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? url : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ActionChip(
      avatar: Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
      label: Text(label),
      backgroundColor: colorScheme.surfaceContainerLow.withValues(alpha: 0.84),
      side: BorderSide(
        color: colorScheme.outlineVariant.withValues(alpha: 0.32),
      ),
      onPressed: onTap,
    );
  }
}
