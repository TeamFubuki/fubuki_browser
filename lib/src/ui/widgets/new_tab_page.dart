import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import '../localization/app_localizations.dart';

class NewTabPage extends StatefulWidget {
  const NewTabPage({
    super.key,
    required this.onSearch,
    this.settings,
  });

  final ValueChanged<String> onSearch;
  final AppSettings? settings;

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

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.surfaceContainerLowest,
            colorScheme.surface,
            colorScheme.surfaceContainerLow,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            left: -20,
            child: _GlowBlob(
              color: colorScheme.primary.withValues(alpha: 0.12),
              size: 220,
            ),
          ),
          Positioned(
            right: -40,
            bottom: -20,
            child: _GlowBlob(
              color: colorScheme.tertiary.withValues(alpha: 0.10),
              size: 200,
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.06),
                        blurRadius: 40,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 34, 32, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    colorScheme.primary.withValues(alpha: 0.18),
                                    colorScheme.surfaceContainerHighest,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'F',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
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
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.isJapanese
                                        ? '検索、移動、再開をすぐに始められる静かなスタート画面です。'
                                        : 'A calm start surface for searching, navigating, and resuming quickly.',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      height: 1.45,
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
                          onSubmitted: widget.onSearch,
                          decoration: InputDecoration(
                            hintText: l10n.searchTheWeb,
                            filled: true,
                            fillColor: colorScheme.surfaceContainerLowest
                                .withValues(alpha: 0.9),
                            prefixIcon: const Icon(Icons.search_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _QuickActionChip(
                              label: settings.searchEngine.label,
                              icon: Icons.travel_explore_rounded,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({
    required this.color,
    required this.size,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0),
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
      avatar: Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
      label: Text(label),
      backgroundColor: colorScheme.surfaceContainerLow.withValues(alpha: 0.78),
      side:
          BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.35)),
      onPressed: onTap,
    );
  }
}
