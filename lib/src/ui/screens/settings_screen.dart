import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../localization/app_localizations.dart';
import 'version_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _homepageController;

  @override
  void initState() {
    super.initState();
    final settings =
        context.read<BrowserController>().settings ?? AppSettings.defaults();
    _homepageController = TextEditingController(text: settings.homepage);
  }

  @override
  void dispose() {
    _homepageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();
    final l10n = AppLocalizations.of(context);

    if (_homepageController.text != settings.homepage) {
      _homepageController.value = TextEditingValue(
        text: settings.homepage,
        selection: TextSelection.collapsed(offset: settings.homepage.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                const _SettingsHero(),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: l10n.browsing,
                  description: l10n.chooseSearchAndHomepage,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<SearchEngine>(
                        initialValue: settings.searchEngine,
                        borderRadius: BorderRadius.circular(18),
                        decoration: _fieldDecoration(l10n.defaultSearchEngine),
                        items: SearchEngine.values
                            .map(
                              (engine) => DropdownMenuItem(
                                value: engine,
                                child: Text(engine.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          controller.updateSettings(
                            settings.copyWith(searchEngine: value),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.newTabExperience,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<NewTabContentMode>(
                        segments: [
                          ButtonSegment(
                            value: NewTabContentMode.fubukiStart,
                            label: Text(l10n.fubukiStart),
                          ),
                          ButtonSegment(
                            value: NewTabContentMode.webPage,
                            label: Text(l10n.webPage),
                          ),
                        ],
                        selected: {settings.newTabContentMode},
                        onSelectionChanged: (selection) {
                          controller.updateSettings(
                            settings.copyWith(
                              newTabContentMode: selection.first,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        settings.newTabContentMode ==
                                NewTabContentMode.fubukiStart
                            ? l10n.startModeDescription
                            : l10n.webModeDescription,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      if (settings.newTabContentMode ==
                          NewTabContentMode.webPage) ...[
                        const SizedBox(height: 18),
                        DropdownButtonFormField<HomepagePreset>(
                          initialValue: settings.homepagePreset,
                          borderRadius: BorderRadius.circular(18),
                          decoration: _fieldDecoration(l10n.homepageSource),
                          items: HomepagePreset.values
                              .map(
                                (preset) => DropdownMenuItem(
                                  value: preset,
                                  child:
                                      Text(_homepagePresetLabel(l10n, preset)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) {
                              return;
                            }
                            controller.updateSettings(
                              settings.copyWith(homepagePreset: value),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _homepageController,
                          decoration: _fieldDecoration(
                            settings.homepagePreset == HomepagePreset.custom
                                ? l10n.homepageUrl
                                : l10n.homepageHint,
                          ),
                          enabled:
                              settings.homepagePreset == HomepagePreset.custom,
                          onFieldSubmitted: (value) {
                            controller.updateSettings(
                              settings.copyWith(homepage: value.trim()),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed:
                                settings.homepagePreset == HomepagePreset.custom
                                    ? () {
                                        controller.updateSettings(
                                          settings.copyWith(
                                            homepage:
                                                _homepageController.text.trim(),
                                          ),
                                        );
                                      }
                                    : null,
                            child: Text(l10n.saveHomepage),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: l10n.appearance,
                  description: l10n.ambientAppearanceDescription,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.keepReadable,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppThemeStyle.values.map((style) {
                          return ChoiceChip(
                            label: Text(_themeLabel(l10n, style)),
                            selected: settings.themeStyle == style,
                            onSelected: (_) {
                              controller.updateSettings(
                                settings.copyWith(themeStyle: style),
                              );
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      DropdownButtonFormField<AppLocaleMode>(
                        initialValue: settings.localeMode,
                        borderRadius: BorderRadius.circular(18),
                        decoration: _fieldDecoration(l10n.language),
                        items: AppLocaleMode.values
                            .map(
                              (localeMode) => DropdownMenuItem(
                                value: localeMode,
                                child: Text(l10n.localeLabel(localeMode)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          controller.updateSettings(
                            settings.copyWith(localeMode: value),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<UiFontFamily>(
                        initialValue: settings.uiFontFamily,
                        borderRadius: BorderRadius.circular(18),
                        decoration: _fieldDecoration(l10n.font),
                        items: UiFontFamily.values
                            .map(
                              (family) => DropdownMenuItem(
                                value: family,
                                child: Text(_fontLabel(l10n, family)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          controller.updateSettings(
                            settings.copyWith(uiFontFamily: value),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: settings.useVerticalTabs,
                        title: Text(l10n.verticalTabs),
                        subtitle: Text(
                          l10n.isJapanese
                              ? '左側にタブ一覧を固定表示します。'
                              : 'Dock the tab list on the left side.',
                        ),
                        onChanged: (value) {
                          controller.updateSettings(
                            settings.copyWith(useVerticalTabs: value),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: '${l10n.adblock} (${l10n.earlyAccess})',
                  description: l10n.adblockDescription,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: settings.adblockEnabled,
                    title: Text(l10n.adblock),
                    subtitle: Text(
                      settings.adblockEnabled
                          ? l10n.adblockStatusOn
                          : l10n.adblockStatusOff,
                    ),
                    onChanged: (value) {
                      controller.updateSettings(
                        settings.copyWith(adblockEnabled: value),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: l10n.shortcuts,
                  description: l10n.shortcutsDescription,
                  child: Column(
                    children: BrowserShortcutAction.values.map((action) {
                      final binding = settings.bindingFor(action);
                      final options = ShortcutCatalog.options[action]!;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: binding.id,
                          borderRadius: BorderRadius.circular(18),
                          decoration: _fieldDecoration(
                              _shortcutActionLabel(l10n, action)),
                          items: options
                              .map(
                                (option) => DropdownMenuItem(
                                  value: option.id,
                                  child: Text(
                                    option.label(
                                      l10n,
                                      isMacOS: Platform.isMacOS,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) {
                              return;
                            }
                            controller.updateSettings(
                              settings.copyWith(
                                shortcutBindings: {
                                  ...settings.shortcutBindings,
                                  action: value,
                                },
                              ),
                            );
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: l10n.data,
                  description: l10n.dataDescription,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final shouldDelete = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(l10n.clearHistoryQuestion),
                            content: Text(l10n.clearHistoryDescription),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).pop(false);
                                },
                                child: Text(l10n.cancel),
                              ),
                              FilledButton(
                                onPressed: () {
                                  Navigator.of(context).pop(true);
                                },
                                child: Text(l10n.clear),
                              ),
                            ],
                          ),
                        );
                        if (shouldDelete != true || !context.mounted) {
                          return;
                        }
                        final messenger = ScaffoldMessenger.of(context);
                        await controller.clearHistory();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(l10n.browsingHistoryCleared),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_sweep_rounded),
                      label: Text(l10n.clearHistory),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: l10n.version,
                  description: l10n.versionDescription,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VersionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.info_outline_rounded),
                      label: Text(l10n.openVersionScreen),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.38),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
      ),
    );
  }

  String _themeLabel(AppLocalizations l10n, AppThemeStyle style) {
    return switch (style) {
      AppThemeStyle.system => l10n.system,
      AppThemeStyle.light => l10n.light,
      AppThemeStyle.gray => l10n.gray,
      AppThemeStyle.dark => l10n.dark,
    };
  }

  String _fontLabel(AppLocalizations l10n, UiFontFamily family) {
    return switch (family) {
      UiFontFamily.system => l10n.system,
      UiFontFamily.modern => l10n.isJapanese ? 'モダン' : 'Modern',
      UiFontFamily.japanese => l10n.isJapanese ? '日本語向け' : 'Japanese Sans',
      UiFontFamily.serif => l10n.isJapanese ? 'セリフ' : 'Serif',
      UiFontFamily.monospace => l10n.isJapanese ? '等幅' : 'Monospace',
    };
  }

  String _homepagePresetLabel(
    AppLocalizations l10n,
    HomepagePreset preset,
  ) {
    return switch (preset) {
      HomepagePreset.selectedSearchEngine => l10n.useSelectedSearchEngine,
      HomepagePreset.google => 'Google',
      HomepagePreset.duckDuckGo => 'DuckDuckGo',
      HomepagePreset.bing => 'Bing',
      HomepagePreset.brave => 'Brave Search',
      HomepagePreset.custom => l10n.customUrl,
    };
  }

  String _shortcutActionLabel(
    AppLocalizations l10n,
    BrowserShortcutAction action,
  ) {
    return switch (action) {
      BrowserShortcutAction.newTab =>
        l10n.isJapanese ? '新しいタブを開く' : 'Open new tab',
      BrowserShortcutAction.closeTab =>
        l10n.isJapanese ? '現在のタブを閉じる' : 'Close current tab',
      BrowserShortcutAction.focusAddressBar =>
        l10n.isJapanese ? 'アドレスバーにフォーカス' : 'Focus address bar',
      BrowserShortcutAction.reloadPage =>
        l10n.isJapanese ? 'ページを再読み込み' : 'Reload page',
      BrowserShortcutAction.nextTab =>
        l10n.isJapanese ? '次のタブへ移動' : 'Go to next tab',
      BrowserShortcutAction.previousTab =>
        l10n.isJapanese ? '前のタブへ移動' : 'Go to previous tab',
      BrowserShortcutAction.openSettings =>
        l10n.isJapanese ? '設定を開く' : 'Open settings',
    };
  }
}

class _SettingsHero extends StatelessWidget {
  const _SettingsHero();

  static const String _blackLogoAsset =
      'assets/branding/Fubuki Browser Black.png';
  static const String _whiteLogoAsset =
      'assets/branding/Fubuki Browser White.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final l10n = AppLocalizations.of(context);
    final logoAsset =
        brightness == Brightness.dark ? _whiteLogoAsset : _blackLogoAsset;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              logoAsset,
              height: 30,
              alignment: Alignment.centerLeft,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text(
              l10n.isJapanese ? 'ブラウザ設定' : 'Browser preferences',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.isJapanese
                  ? 'UI と操作感の基本設定をここでまとめて調整できます。'
                  : 'Core behavior lives here so the browsing surface stays focused.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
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
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}
