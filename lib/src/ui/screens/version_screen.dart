import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_version.dart';
import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../localization/app_localizations.dart';

class VersionScreen extends StatelessWidget {
  const VersionScreen({super.key});

  static const String _blackLogoAsset =
      'assets/branding/Fubuki Browser Black.png';
  static const String _whiteLogoAsset =
      'assets/branding/Fubuki Browser White.png';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final controller = context.watch<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();
    final logoAsset =
        brightness == Brightness.dark ? _whiteLogoAsset : _blackLogoAsset;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.version)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: colorScheme.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          logoAsset,
                          height: 60,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          AppVersion.appName,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppVersion.packageName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.currentBuildConfiguration,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _InfoSection(
                  title: l10n.application,
                  children: [
                    _InfoTile(
                        label: l10n.version, value: AppVersion.fullVersion),
                    _InfoTile(
                        label: l10n.package, value: AppVersion.packageName),
                  ],
                ),
                const SizedBox(height: 18),
                _InfoSection(
                  title: l10n.activeSettings,
                  children: [
                    _InfoTile(
                      label: l10n.searchEngine,
                      value: settings.searchEngine.label,
                    ),
                    _InfoTile(
                      label: l10n.themeMode,
                      value: switch (settings.themeStyle) {
                        AppThemeStyle.system => l10n.system,
                        AppThemeStyle.light => l10n.light,
                        AppThemeStyle.gray => l10n.gray,
                        AppThemeStyle.dark => l10n.dark,
                      },
                    ),
                    _InfoTile(
                      label: l10n.newTabExperience,
                      value: settings.usesFubukiStart
                          ? l10n.fubukiStart
                          : l10n.webPage,
                    ),
                    _InfoTile(
                      label: l10n.homepage,
                      value: settings.usesFubukiStart
                          ? l10n.fubukiStart
                          : settings.resolvedHomepageUrl,
                    ),
                    _InfoTile(
                      label: l10n.language,
                      value: l10n.localeLabel(settings.localeMode),
                    ),
                    _InfoTile(
                      label: l10n.font,
                      value: switch (settings.uiFontFamily) {
                        UiFontFamily.system => l10n.system,
                        UiFontFamily.modern => 'Modern',
                        UiFontFamily.japanese => 'Japanese Sans',
                        UiFontFamily.serif => 'Serif',
                        UiFontFamily.monospace => 'Monospace',
                      },
                    ),
                    _InfoTile(
                      label: l10n.verticalTabs,
                      value: settings.useVerticalTabs
                          ? l10n.enabled
                          : l10n.disabled,
                    ),
                    _InfoTile(
                      label: '${l10n.adblock} (${l10n.earlyAccess})',
                      value: settings.adblockEnabled
                          ? l10n.enabled
                          : l10n.disabled,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _InfoSection(
                  title: l10n.runtime,
                  children: [
                    _InfoTile(
                      label: l10n.engine,
                      value: 'CEF-backed desktop runtime',
                    ),
                    _InfoTile(
                      label: l10n.extensionPolicy,
                      value: l10n.extensionDisabled,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 132,
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
