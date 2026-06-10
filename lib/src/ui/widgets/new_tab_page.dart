import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import '../localization/app_localizations.dart';

const String _fubukiLogoAsset = 'assets/branding/Fubuki Logo.png';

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

    return ColoredBox(
      color: colorScheme.surfaceContainerLowest,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.42),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
