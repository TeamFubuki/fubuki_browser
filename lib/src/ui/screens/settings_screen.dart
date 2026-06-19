import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_version.dart';
import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../../core/services/settings_search_filter.dart';
import '../localization/app_localizations.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.showHero = true,
  });

  final bool showHero;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const double _maxWidth = 1180;
  static const double _sidebarWidth = 232;
  static const double _macHeaderTopInset = 18;

  late final TextEditingController _searchController;
  late final TextEditingController _homepageController;
  _SettingsCategory _selectedCategory = _SettingsCategory.appearance;

  @override
  void initState() {
    super.initState();
    final settings =
        context.read<BrowserController>().settings ?? AppSettings.defaults();
    _searchController = TextEditingController();
    _homepageController = TextEditingController(text: settings.homepage);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _homepageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();
    final l10n = AppLocalizations.of(context);
    final isMacOS = Platform.isMacOS;

    if (_homepageController.text != settings.homepage) {
      _homepageController.value = TextEditingValue(
        text: settings.homepage,
        selection: TextSelection.collapsed(offset: settings.homepage.length),
      );
    }

    final sections = _buildSections(context, controller, settings, l10n);
    final query = _searchController.text.trim().toLowerCase();
    final visibleSections = query.isEmpty
        ? sections
            .where((section) => section.category == _selectedCategory)
            .toList()
        : sections.where((section) => section.matches(query)).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        toolbarHeight: isMacOS ? 76 : kToolbarHeight,
        leadingWidth: isMacOS ? 84 : null,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? Padding(
                padding: EdgeInsets.only(
                  left: isMacOS ? 16 : 4,
                  top: isMacOS ? _macHeaderTopInset : 0,
                ),
                child: const Align(
                  alignment: Alignment.topLeft,
                  child: BackButton(),
                ),
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(top: isMacOS ? _macHeaderTopInset : 0),
          child: Text(l10n.settings),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _sidebarWidth,
                    child: _SettingsSidebar(
                      selected: _selectedCategory,
                      onSelected: (category) {
                        setState(() {
                          _selectedCategory = category;
                          _searchController.clear();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: l10n.searchSettings,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.controlRadius,
                              ),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: visibleSections.isEmpty
                              ? Center(child: Text(l10n.noSettingsResults))
                              : ListView.separated(
                                  itemCount: visibleSections.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 14),
                                  itemBuilder: (context, index) {
                                    return _SettingsSectionCard(
                                      section: visibleSections[index],
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_SettingsSection> _buildSections(
    BuildContext context,
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return [
      _SettingsSection(
        category: _SettingsCategory.appearance,
        title: l10n.appearance,
        description: l10n.appearanceDescription,
        keywords: [
          l10n.themeMode,
          l10n.language,
          l10n.font,
          l10n.grayMode,
          l10n.webRequestLanguage,
        ],
        child: Column(
          children: [
            _SettingBlock(
              title: l10n.themeMode,
              description: l10n.keepReadable,
              control: Wrap(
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
            ),
            _SettingBlock(
              title: l10n.language,
              description: l10n.appliedImmediately,
              control: DropdownButtonFormField<AppLocaleMode>(
                initialValue: settings.localeMode,
                decoration: _fieldDecoration(l10n.language),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                items: AppLocaleMode.values.map((mode) {
                  return DropdownMenuItem(
                    value: mode,
                    child: Text(l10n.localeLabel(mode)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    controller.updateSettings(
                      settings.copyWith(localeMode: value),
                    );
                  }
                },
              ),
            ),
            _SettingBlock(
              title: l10n.font,
              description: l10n.appliedImmediately,
              control: DropdownButtonFormField<UiFontFamily>(
                initialValue: settings.uiFontFamily,
                decoration: _fieldDecoration(l10n.font),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                items: UiFontFamily.values.map((family) {
                  return DropdownMenuItem(
                    value: family,
                    child: Text(_fontLabel(l10n, family)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    controller.updateSettings(
                      settings.copyWith(uiFontFamily: value),
                    );
                  }
                },
              ),
            ),
            _SettingBlock(
              title: l10n.webRequestLanguage,
              description: l10n.webRequestLanguageDescription,
              control: DropdownButtonFormField<WebRequestLanguage>(
                initialValue: settings.webRequestLanguage,
                decoration: _fieldDecoration(l10n.webRequestLanguage),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                items: WebRequestLanguage.values.map((lang) {
                  return DropdownMenuItem(
                    value: lang,
                    child: Text(l10n.webRequestLanguageLabel(lang)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    controller.updateSettings(
                      settings.copyWith(webRequestLanguage: value),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.search,
        title: l10n.search,
        description: l10n.chooseSearchAndHomepage,
        keywords: [l10n.defaultSearchEngine, l10n.searchEngine],
        child: _SettingBlock(
          title: l10n.defaultSearchEngine,
          description: l10n.isJapanese
              ? 'アドレスバーと Fubuki Start の検索に使います。'
              : 'Used by the address bar and Fubuki Start search.',
          control: DropdownButtonFormField<SearchEngine>(
            initialValue: settings.searchEngine,
            decoration: _fieldDecoration(l10n.defaultSearchEngine),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            items: SearchEngine.values.map((engine) {
              return DropdownMenuItem(
                value: engine,
                child: Text(engine.label),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                controller.updateSettings(
                  settings.copyWith(searchEngine: value),
                );
              }
            },
          ),
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.home,
        title: l10n.newTabAndHome,
        description: l10n.startModeDescription,
        keywords: [l10n.homepage, l10n.newTabExperience, l10n.fubukiStart],
        child: Column(
          children: [
            _SettingBlock(
              title: l10n.newTabExperience,
              description:
                  settings.newTabContentMode == NewTabContentMode.fubukiStart
                      ? l10n.startModeDescription
                      : l10n.webModeDescription,
              control: SegmentedButton<NewTabContentMode>(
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
                    settings.copyWith(newTabContentMode: selection.first),
                  );
                },
              ),
            ),
            _SettingBlock(
              title: l10n.homepage,
              description: l10n.homepageHint,
              control: Column(
                children: [
                  DropdownButtonFormField<HomepagePreset>(
                    initialValue: settings.homepagePreset,
                    decoration: _fieldDecoration(l10n.homepageSource),
                    borderRadius: BorderRadius.circular(
                      AppTheme.controlRadius,
                    ),
                    items: HomepagePreset.values.map((preset) {
                      return DropdownMenuItem(
                        value: preset,
                        child: Text(_homepagePresetLabel(l10n, preset)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.updateSettings(
                          settings.copyWith(homepagePreset: value),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _homepageController,
                    decoration: _fieldDecoration(l10n.homepageUrl),
                    enabled: settings.homepagePreset == HomepagePreset.custom,
                    onFieldSubmitted: (value) {
                      controller.updateSettings(
                        settings.copyWith(homepage: value.trim()),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed:
                          settings.homepagePreset == HomepagePreset.custom
                              ? () {
                                  controller.updateSettings(
                                    settings.copyWith(
                                      homepage: _homepageController.text.trim(),
                                    ),
                                  );
                                }
                              : null,
                      child: Text(l10n.saveHomepage),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.tabs,
        title: l10n.tabs,
        description: l10n.tabsDescription,
        keywords: [l10n.verticalTabs],
        child: _SettingBlock(
          title: l10n.verticalTabs,
          description: l10n.isJapanese
              ? '左側にタブ一覧を固定表示します。'
              : 'Dock the tab list on the left side.',
          control: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: settings.useVerticalTabs,
            title:
                Text(settings.useVerticalTabs ? l10n.enabled : l10n.disabled),
            onChanged: (value) {
              controller.updateSettings(
                settings.copyWith(useVerticalTabs: value),
              );
            },
          ),
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.shortcuts,
        title: l10n.shortcuts,
        description: l10n.shortcutsDescription,
        keywords: BrowserShortcutAction.values
            .map((action) => _shortcutActionLabel(l10n, action))
            .toList(),
        child: Column(
          children: BrowserShortcutAction.values.map((action) {
            final binding = settings.bindingFor(action);
            final options = ShortcutCatalog.options[action]!;
            return _SettingBlock(
              title: _shortcutActionLabel(l10n, action),
              description: l10n.appliedImmediately,
              control: DropdownButtonFormField<String>(
                initialValue: binding.id,
                decoration:
                    _fieldDecoration(_shortcutActionLabel(l10n, action)),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                items: options.map((option) {
                  return DropdownMenuItem(
                    value: option.id,
                    child: Text(
                      option.label(l10n, isMacOS: Platform.isMacOS),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    controller.updateSettings(
                      settings.copyWith(
                        shortcutBindings: {
                          ...settings.shortcutBindings,
                          action: value,
                        },
                      ),
                    );
                  }
                },
              ),
            );
          }).toList(),
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.downloads,
        title: l10n.downloads,
        description: l10n.downloadsDescription,
        keywords: [
          l10n.downloadLocation,
          l10n.downloadLocationManaged,
          l10n.chooseFolder,
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingBlock(
              title: l10n.downloadLocation,
              description: l10n.downloadLocationDescription,
              control: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DirectoryPreview(
                    icon: Icons.folder_copy_outlined,
                    label: settings.downloadDirectoryPath ??
                        l10n.downloadLocationDefault,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: !controller.canChooseDownloadDirectory
                            ? null
                            : () async {
                                final changed =
                                    await controller.chooseDownloadDirectory();
                                if (!context.mounted || !changed) {
                                  return;
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.downloadLocationUpdated,
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.create_new_folder_outlined),
                        label: Text(l10n.chooseFolder),
                      ),
                      if (settings.downloadDirectoryPath != null)
                        TextButton.icon(
                          onPressed: () async {
                            await controller.clearDownloadDirectory();
                          },
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: Text(l10n.useDefault),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _InfoLine(
              leading: Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              text: controller.canChooseDownloadDirectory
                  ? l10n.downloadLocationManaged
                  : l10n.downloadLocationUnsupported,
            ),
          ],
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.privacy,
        title: l10n.privacy,
        description: l10n.privacyDescription,
        keywords: [l10n.clearHistory, l10n.resetSettings],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingBlock(
              title: l10n.clearHistory,
              description: l10n.clearHistoryDescription,
              control: FilledButton.tonalIcon(
                onPressed: () async {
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
                  if (shouldDelete != true || !context.mounted) {
                    return;
                  }
                  final messenger = ScaffoldMessenger.of(context);
                  await controller.clearHistory();
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.browsingHistoryCleared)),
                  );
                },
                icon: const Icon(Icons.delete_sweep_rounded),
                label: Text(l10n.clearHistory),
              ),
            ),
            _SettingBlock(
              title: l10n.resetSettings,
              description: l10n.resetSettingsDescription,
              control: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                ),
                onPressed: () async {
                  final shouldReset = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(l10n.resetSettingsQuestion),
                      content: Text(l10n.resetSettingsDescription),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(l10n.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: Text(l10n.resetSettings),
                        ),
                      ],
                    ),
                  );
                  if (shouldReset != true || !context.mounted) {
                    return;
                  }
                  final messenger = ScaffoldMessenger.of(context);
                  await controller.resetSettings();
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.settingsReset)),
                  );
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.resetSettings),
              ),
            ),
          ],
        ),
      ),
      _SettingsSection(
        category: _SettingsCategory.developer,
        title: l10n.developer,
        description: l10n.developerDescription,
        keywords: [l10n.version, l10n.runtime, l10n.extensionPolicy],
        child: Column(
          children: [
            _InfoLine(
              leading: _VersionLogo(),
              text: 'Fubuki Browser v${AppVersion.versionName}',
            ),
            const SizedBox(height: 10),
            _InfoLine(
              leading: Icon(
                Icons.memory_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              text: '${l10n.runtime}: ${controller.engineRuntimeName}',
            ),
            const SizedBox(height: 10),
            _InfoLine(
              leading: Icon(
                Icons.extension_off_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              text: '${l10n.extensionPolicy}: ${l10n.extensionDisabled}',
            ),
            const SizedBox(height: 10),
            _InfoLine(
              leading: Icon(
                Icons.bolt_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              text: l10n.restartRequired,
            ),
          ],
        ),
      ),
    ];
  }

  InputDecoration _fieldDecoration(String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: colorScheme.surfaceContainerLow.withValues(alpha: 0.75),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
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
      BrowserShortcutAction.openCommandBar =>
        l10n.isJapanese ? 'Command Bar を開く' : 'Open command bar',
      BrowserShortcutAction.newTab =>
        l10n.isJapanese ? '新しいタブを開く' : 'Open new tab',
      BrowserShortcutAction.closeTab =>
        l10n.isJapanese ? '現在のタブを閉じる' : 'Close current tab',
      BrowserShortcutAction.focusAddressBar =>
        l10n.isJapanese ? 'アドレスバーにフォーカス' : 'Focus address bar',
      BrowserShortcutAction.toggleBookmark =>
        l10n.isJapanese ? 'ブックマークを切り替え' : 'Toggle bookmark',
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

class _SettingsSidebar extends StatelessWidget {
  const _SettingsSidebar({
    required this.selected,
    required this.onSelected,
  });

  final _SettingsCategory selected;
  final ValueChanged<_SettingsCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.76),
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      child: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          for (final category in _SettingsCategory.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                selected: selected == category,
                selectedTileColor:
                    colorScheme.primaryContainer.withValues(alpha: 0.72),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.compactRadius),
                ),
                leading: Icon(category.icon),
                title: Text(category.label(AppLocalizations.of(context))),
                onTap: () => onSelected(category),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({required this.section});

  final _SettingsSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              section.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              section.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            section.child,
          ],
        ),
      ),
    );
  }
}

class _SettingBlock extends StatelessWidget {
  const _SettingBlock({
    required this.title,
    required this.description,
    required this.control,
  });

  final String title;
  final String description;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 22),
          Expanded(flex: 6, child: control),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.leading, required this.text});

  final Widget leading;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 18, height: 18, child: Center(child: leading)),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _DirectoryPreview extends StatelessWidget {
  const _DirectoryPreview({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VersionLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/Fubuki Logo.png',
      width: 18,
      height: 18,
      filterQuality: FilterQuality.medium,
    );
  }
}

class _SettingsSection {
  const _SettingsSection({
    required this.category,
    required this.title,
    required this.description,
    required this.keywords,
    required this.child,
  });

  final _SettingsCategory category;
  final String title;
  final String description;
  final List<String> keywords;
  final Widget child;

  bool matches(String query) {
    return SettingsSearchFilter.matches(
      query: query,
      fields: [title, description, ...keywords],
    );
  }
}

enum _SettingsCategory {
  appearance(Icons.palette_outlined),
  search(Icons.search_rounded),
  home(Icons.home_outlined),
  tabs(Icons.tab_rounded),
  shortcuts(Icons.keyboard_rounded),
  downloads(Icons.download_rounded),
  privacy(Icons.privacy_tip_outlined),
  developer(Icons.code_rounded);

  const _SettingsCategory(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) {
    return switch (this) {
      _SettingsCategory.appearance => l10n.appearance,
      _SettingsCategory.search => l10n.search,
      _SettingsCategory.home => l10n.newTabAndHome,
      _SettingsCategory.tabs => l10n.tabs,
      _SettingsCategory.shortcuts => l10n.shortcuts,
      _SettingsCategory.downloads => l10n.downloads,
      _SettingsCategory.privacy => l10n.privacy,
      _SettingsCategory.developer => l10n.developer,
    };
  }
}
