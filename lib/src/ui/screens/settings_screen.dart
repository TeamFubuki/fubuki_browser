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
  static const double _maxWidth = 1220;
  static const double _sidebarWidth = 244;
  static const double _macHeaderTopInset = 18;
  static const List<int> _commandBarResultCounts = [8, 12, 18, 24];

  late final TextEditingController _searchController;
  late final TextEditingController _homepageController;
  _SettingsCategory _selectedCategory = _SettingsCategory.general;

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

    final pages = _buildPages(context, controller, settings, l10n);
    final selectedPage = pages.firstWhere(
      (page) => page.category == _selectedCategory,
      orElse: () => pages.first,
    );
    final query = _searchController.text.trim().toLowerCase();
    final searchResults = query.isEmpty
        ? const <_SettingsSearchResult>[]
        : [
            for (final page in pages)
              for (final panel in page.panels)
                if (panel.matches(query))
                  _SettingsSearchResult(page: page, panel: panel),
          ];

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
                          ),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: query.isEmpty
                              ? _SettingsPageView(page: selectedPage)
                              : _SettingsSearchResultsView(
                                  l10n: l10n,
                                  results: searchResults,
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

  List<_SettingsPage> _buildPages(
    BuildContext context,
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return [
      _SettingsPage(
        category: _SettingsCategory.general,
        title: l10n.general,
        description: l10n.generalDescription,
        icon: Icons.tune_rounded,
        panels: [
          _SettingsPanel(
            title: l10n.appearance,
            description: l10n.appearanceDescription,
            keywords: [
              l10n.themeMode,
              l10n.grayMode,
              l10n.keepReadable,
            ],
            child: _buildAppearancePanel(controller, settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.language,
            description: l10n.appliedImmediately,
            keywords: [l10n.language, l10n.font],
            child: _buildLanguagePanel(controller, settings, l10n),
          ),
        ],
      ),
      _SettingsPage(
        category: _SettingsCategory.browsing,
        title: l10n.browsing,
        description: l10n.chooseSearchAndHomepage,
        icon: Icons.public_rounded,
        panels: [
          _SettingsPanel(
            title: l10n.search,
            description: l10n.chooseSearchAndHomepage,
            keywords: [l10n.defaultSearchEngine, l10n.searchEngine],
            child: _buildSearchPanel(controller, settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.newTabAndHome,
            description: l10n.startModeDescription,
            keywords: [
              l10n.newTabExperience,
              l10n.homepage,
              l10n.fubukiStart,
            ],
            child: _buildHomePanel(controller, settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.tabs,
            description: l10n.tabsDescription,
            keywords: [l10n.verticalTabs],
            child: _buildTabsPanel(controller, settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.downloads,
            description: l10n.downloadsDescription,
            keywords: [
              l10n.downloadLocation,
              l10n.downloadLocationManaged,
              l10n.chooseFolder,
            ],
            child: _buildDownloadsPanel(context, controller, settings, l10n),
          ),
        ],
      ),
      _SettingsPage(
        category: _SettingsCategory.commandBar,
        title: l10n.commandBar,
        description: l10n.commandBarDescription,
        icon: Icons.keyboard_command_key_rounded,
        panels: [
          _SettingsPanel(
            title: l10n.commandBarSettings,
            description: l10n.commandBarPreviewDescription,
            keywords: [
              l10n.commandBarOpenShortcut,
              l10n.commandBarSources,
              l10n.commandBarDensity,
            ],
            child: _buildCommandBarOverviewPanel(settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.commandBarSources,
            description: l10n.commandBarSourcesDescription,
            keywords: [
              l10n.commandBarSourceCommands,
              l10n.commandBarSourceTabs,
              l10n.commandBarSourceBookmarks,
              l10n.commandBarSourceHistory,
              l10n.commandBarSourceActions,
            ],
            child: _buildCommandBarSourcesPanel(controller, settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.commandBarDensity,
            description: l10n.commandBarDensityDescription,
            keywords: [
              for (final count in _commandBarResultCounts)
                l10n.commandBarResultsCount(count),
            ],
            child: _buildCommandBarDensityPanel(controller, settings, l10n),
          ),
        ],
      ),
      _SettingsPage(
        category: _SettingsCategory.shortcuts,
        title: l10n.shortcuts,
        description: l10n.shortcutsDescription,
        icon: Icons.keyboard_rounded,
        panels: [
          _SettingsPanel(
            title: l10n.shortcuts,
            description: l10n.shortcutsDescription,
            keywords: [
              for (final action in BrowserShortcutAction.values)
                _shortcutActionLabel(l10n, action),
            ],
            child: _buildShortcutsPanel(controller, settings, l10n),
          ),
        ],
      ),
      _SettingsPage(
        category: _SettingsCategory.privacy,
        title: l10n.privacy,
        description: l10n.privacyDescription,
        icon: Icons.privacy_tip_outlined,
        panels: [
          _SettingsPanel(
            title: l10n.data,
            description: l10n.privacyDescription,
            keywords: [l10n.clearHistory, l10n.resetSettings],
            child: _buildPrivacyPanel(context, controller, l10n),
          ),
        ],
      ),
      _SettingsPage(
        category: _SettingsCategory.information,
        title: l10n.information,
        description: l10n.informationDescription,
        icon: Icons.info_outline_rounded,
        panels: [
          _SettingsPanel(
            title: l10n.informationHeroTitle,
            description: l10n.informationHeroBody,
            keywords: [
              l10n.version,
              l10n.runtime,
              l10n.package,
              l10n.currentPlatform,
            ],
            child: _buildInformationHero(settings, l10n),
          ),
          _SettingsPanel(
            title: l10n.activeSettings,
            description: l10n.versionDescription,
            keywords: [
              l10n.currentTheme,
              l10n.currentLocale,
              l10n.currentTabLayout,
              l10n.currentCommandBar,
            ],
            child: _buildInformationDetails(settings, l10n),
          ),
        ],
      ),
    ];
  }

  Widget _buildAppearancePanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return Column(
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
                  controller
                      .updateSettings(settings.copyWith(themeStyle: style));
                },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildLanguagePanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return Column(
      children: [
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
                controller.updateSettings(settings.copyWith(localeMode: value));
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
      ],
    );
  }

  Widget _buildSearchPanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return _SettingBlock(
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
            controller.updateSettings(settings.copyWith(searchEngine: value));
          }
        },
      ),
    );
  }

  Widget _buildHomePanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return Column(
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
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                items: HomepagePreset.values.map((preset) {
                  return DropdownMenuItem(
                    value: preset,
                    child: Text(_homepagePresetLabel(l10n, preset)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    controller.updateSettings(
                        settings.copyWith(homepagePreset: value));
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
                  onPressed: settings.homepagePreset == HomepagePreset.custom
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
    );
  }

  Widget _buildTabsPanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return _SettingBlock(
      title: l10n.verticalTabs,
      description: l10n.isJapanese
          ? '左側にタブ一覧を固定表示します。'
          : 'Dock the tab list on the left side.',
      control: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        value: settings.useVerticalTabs,
        title: Text(settings.useVerticalTabs ? l10n.enabled : l10n.disabled),
        onChanged: (value) {
          controller.updateSettings(settings.copyWith(useVerticalTabs: value));
        },
      ),
    );
  }

  Widget _buildDownloadsPanel(
    BuildContext context,
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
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
                                content: Text(l10n.downloadLocationUpdated),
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
    );
  }

  Widget _buildCommandBarOverviewPanel(
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    final enabledSections = CommandBarSection.values
        .where(settings.isCommandBarSectionEnabled)
        .map((section) => _commandBarSectionLabel(l10n, section))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.panelRadius),
            gradient: LinearGradient(
              colors: [
                const Color(0xFF23404D).withValues(alpha: 0.96),
                const Color(0xFF5C7C87).withValues(alpha: 0.9),
                const Color(0xFFB8C6CC).withValues(alpha: 0.72),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _VersionLogo(size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.commandBarSettings,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.commandBarPreviewDescription,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _StatChip(
                      label: l10n.commandBarOpenShortcut,
                      value: settings
                          .bindingFor(BrowserShortcutAction.openCommandBar)
                          .label(l10n, isMacOS: Platform.isMacOS),
                    ),
                    _StatChip(
                      label: l10n.commandBarDensity,
                      value: l10n.commandBarResultsCount(
                        settings.commandBarMaxResults,
                      ),
                    ),
                    _StatChip(
                      label: l10n.enabledSources,
                      value: '${enabledSections.length}',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _InfoLine(
          leading: Icon(
            Icons.dashboard_customize_outlined,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          text: enabledSections.join(' · '),
        ),
      ],
    );
  }

  Widget _buildCommandBarSourcesPanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return Column(
      children: CommandBarSection.values.map((section) {
        final enabled = settings.isCommandBarSectionEnabled(section);
        return _SettingBlock(
          title: _commandBarSectionLabel(l10n, section),
          description: _commandBarSectionDescription(l10n, section),
          control: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: enabled,
            title: Text(enabled ? l10n.enabled : l10n.disabled),
            onChanged: (value) {
              controller.updateSettings(
                settings.copyWith(
                  commandBarSectionVisibility: {
                    ...settings.commandBarSectionVisibility,
                    section: value,
                  },
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCommandBarDensityPanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return _SettingBlock(
      title: l10n.commandBarDensity,
      description: l10n.commandBarDensityDescription,
      control: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _commandBarResultCounts.map((count) {
          return ChoiceChip(
            label: Text(l10n.commandBarResultsCount(count)),
            selected: settings.commandBarMaxResults == count,
            onSelected: (_) {
              controller.updateSettings(
                settings.copyWith(commandBarMaxResults: count),
              );
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildShortcutsPanel(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return Column(
      children: BrowserShortcutAction.values.map((action) {
        final binding = settings.bindingFor(action);
        final options = ShortcutCatalog.options[action]!;
        return _SettingBlock(
          title: _shortcutActionLabel(l10n, action),
          description: action == BrowserShortcutAction.openCommandBar
              ? l10n.commandBarOpenShortcutDescription
              : l10n.appliedImmediately,
          control: DropdownButtonFormField<String>(
            initialValue: binding.id,
            decoration: _fieldDecoration(_shortcutActionLabel(l10n, action)),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            items: options.map((option) {
              return DropdownMenuItem(
                value: option.id,
                child: Text(option.label(l10n, isMacOS: Platform.isMacOS)),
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
    );
  }

  Widget _buildPrivacyPanel(
    BuildContext context,
    BrowserController controller,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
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
    );
  }

  Widget _buildInformationHero(
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.panelRadius),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF13222D),
            const Color(0xFF325161),
            const Color(0xFF7C9AA4),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _VersionLogo(size: 42),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppVersion.appName,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.currentBuildConfiguration,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.84),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatChip(
                  label: l10n.version,
                  value: AppVersion.versionName,
                  dark: true,
                ),
                _StatChip(
                  label: l10n.buildNumberLabel,
                  value: AppVersion.buildNumber,
                  dark: true,
                ),
                _StatChip(
                  label: l10n.package,
                  value: AppVersion.packageName,
                  dark: true,
                ),
                _StatChip(
                  label: l10n.currentPlatform,
                  value: _platformLabel(),
                  dark: true,
                ),
                _StatChip(
                  label: l10n.runtime,
                  value: l10n.runtimeDesktopAdapter,
                  dark: true,
                ),
              ],
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _SummaryPill(
                  label: _themeLabel(l10n, settings.themeStyle),
                  dark: true,
                ),
                _SummaryPill(
                  label: l10n.localeLabel(settings.localeMode),
                  dark: true,
                ),
                _SummaryPill(
                  label: settings.useVerticalTabs
                      ? l10n.verticalTabs
                      : l10n.horizontalTabs,
                  dark: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInformationDetails(
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    final enabledSections = CommandBarSection.values
        .where(settings.isCommandBarSectionEnabled)
        .map((section) => _commandBarSectionLabel(l10n, section))
        .join(' / ');

    return Column(
      children: [
        _SettingBlock(
          title: l10n.configuration,
          description: l10n.versionDescription,
          control: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoLine(
                leading: const Icon(Icons.palette_outlined, size: 18),
                text:
                    '${l10n.currentTheme}: ${_themeLabel(l10n, settings.themeStyle)}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading: const Icon(Icons.translate_rounded, size: 18),
                text:
                    '${l10n.currentLocale}: ${l10n.localeLabel(settings.localeMode)}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading: const Icon(Icons.view_sidebar_rounded, size: 18),
                text:
                    '${l10n.currentTabLayout}: ${settings.useVerticalTabs ? l10n.verticalTabs : l10n.horizontalTabs}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading:
                    const Icon(Icons.keyboard_command_key_rounded, size: 18),
                text:
                    '${l10n.currentCommandBar}: $enabledSections (${l10n.commandBarResultsCount(settings.commandBarMaxResults)})',
              ),
            ],
          ),
        ),
        _SettingBlock(
          title: l10n.application,
          description: l10n.developerDescription,
          control: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoLine(
                leading: const _VersionLogo(size: 18),
                text: '${AppVersion.appName} v${AppVersion.fullVersion}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading: const Icon(Icons.memory_rounded, size: 18),
                text: '${l10n.runtime}: ${l10n.runtimeDesktopAdapter}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading: const Icon(Icons.extension_off_rounded, size: 18),
                text: '${l10n.extensionPolicy}: ${l10n.extensionDisabled}',
              ),
              const SizedBox(height: 10),
              _InfoLine(
                leading: const Icon(Icons.bolt_rounded, size: 18),
                text: l10n.restartRequired,
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(labelText: label);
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
      BrowserShortcutAction.openCommandBar => l10n.openCommandBarAction,
      BrowserShortcutAction.newTab => l10n.openNewTabAction,
      BrowserShortcutAction.closeTab => l10n.closeCurrentTabAction,
      BrowserShortcutAction.focusAddressBar =>
        l10n.isJapanese ? 'アドレスバーにフォーカス' : 'Focus address bar',
      BrowserShortcutAction.toggleBookmark =>
        l10n.isJapanese ? 'ブックマークを切り替え' : 'Toggle bookmark',
      BrowserShortcutAction.reloadPage => l10n.reload,
      BrowserShortcutAction.nextTab =>
        l10n.isJapanese ? '次のタブへ移動' : 'Go to next tab',
      BrowserShortcutAction.previousTab =>
        l10n.isJapanese ? '前のタブへ移動' : 'Go to previous tab',
      BrowserShortcutAction.openSettings => l10n.openSettingsAction,
    };
  }

  String _commandBarSectionLabel(
    AppLocalizations l10n,
    CommandBarSection section,
  ) {
    return switch (section) {
      CommandBarSection.commands => l10n.commandBarSourceCommands,
      CommandBarSection.tabs => l10n.commandBarSourceTabs,
      CommandBarSection.bookmarks => l10n.commandBarSourceBookmarks,
      CommandBarSection.history => l10n.commandBarSourceHistory,
      CommandBarSection.actions => l10n.commandBarSourceActions,
    };
  }

  String _commandBarSectionDescription(
    AppLocalizations l10n,
    CommandBarSection section,
  ) {
    return switch (section) {
      CommandBarSection.commands => l10n.commandBarSourceCommandsDescription,
      CommandBarSection.tabs => l10n.commandBarSourceTabsDescription,
      CommandBarSection.bookmarks => l10n.commandBarSourceBookmarksDescription,
      CommandBarSection.history => l10n.commandBarSourceHistoryDescription,
      CommandBarSection.actions => l10n.commandBarSourceActionsDescription,
    };
  }

  String _platformLabel() {
    final os = Platform.operatingSystem;
    return os.isEmpty ? 'desktop' : '${os[0].toUpperCase()}${os.substring(1)}';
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(AppTheme.panelRadius),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settings,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.isJapanese
                        ? '機能ごとに整理された設定ページ'
                        : 'Settings organized by task and surface',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final category in _SettingsCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        selected: selected == category,
                        selectedTileColor: colorScheme.primaryContainer
                            .withValues(alpha: 0.78),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.compactRadius,
                          ),
                        ),
                        leading: Icon(category.icon),
                        title: Text(category.label(l10n)),
                        subtitle: Text(
                          category.subtitle(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => onSelected(category),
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

class _SettingsPageView extends StatelessWidget {
  const _SettingsPageView({required this.page});

  final _SettingsPage page;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SettingsPageHeader(page: page),
        const SizedBox(height: 14),
        Expanded(
          child: ListView.separated(
            itemCount: page.panels.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              return _SettingsSectionCard(panel: page.panels[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _SettingsSearchResultsView extends StatelessWidget {
  const _SettingsSearchResultsView({
    required this.l10n,
    required this.results,
  });

  final AppLocalizations l10n;
  final List<_SettingsSearchResult> results;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(child: Text(l10n.noSettingsResults));
    }

    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final result = results[index];
        return _SettingsSectionCard(
          panel: result.panel,
          pageLabel: result.page.title,
          pageIcon: result.page.icon,
        );
      },
    );
  }
}

class _SettingsPageHeader extends StatelessWidget {
  const _SettingsPageHeader({required this.page});

  final _SettingsPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppTheme.panelRadius),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(page.icon, color: colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    page.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    page.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _SummaryPill(label: '${page.panels.length} panels'),
          ],
        ),
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.panel,
    this.pageLabel,
    this.pageIcon,
  });

  final _SettingsPanel panel;
  final String? pageLabel;
  final IconData? pageIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(AppTheme.panelRadius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pageLabel != null) ...[
              _SummaryPill(
                label: pageLabel!,
                icon: pageIcon,
              ),
              const SizedBox(height: 12),
            ],
            Text(
              panel.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              panel.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            panel.child,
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
  const _VersionLogo({this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/Fubuki Logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    this.icon,
    this.dark = false,
  });

  final String label;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = dark
        ? Colors.white.withValues(alpha: 0.12)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.8);
    final foregroundColor = dark ? Colors.white : colorScheme.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.pillRadius),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.18)
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: foregroundColor),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.dark = false,
  });

  final String label;
  final String value;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foregroundColor = dark ? Colors.white : colorScheme.onSurface;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 148),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark
              ? Colors.white.withValues(alpha: 0.1)
              : colorScheme.surfaceContainerHigh.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: 0.16)
                : colorScheme.outlineVariant.withValues(alpha: 0.52),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: foregroundColor.withValues(alpha: 0.72),
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsPage {
  const _SettingsPage({
    required this.category,
    required this.title,
    required this.description,
    required this.icon,
    required this.panels,
  });

  final _SettingsCategory category;
  final String title;
  final String description;
  final IconData icon;
  final List<_SettingsPanel> panels;
}

class _SettingsPanel {
  const _SettingsPanel({
    required this.title,
    required this.description,
    required this.keywords,
    required this.child,
  });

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

class _SettingsSearchResult {
  const _SettingsSearchResult({
    required this.page,
    required this.panel,
  });

  final _SettingsPage page;
  final _SettingsPanel panel;
}

enum _SettingsCategory {
  general(Icons.tune_rounded),
  browsing(Icons.public_rounded),
  commandBar(Icons.keyboard_command_key_rounded),
  shortcuts(Icons.keyboard_rounded),
  privacy(Icons.privacy_tip_outlined),
  information(Icons.info_outline_rounded);

  const _SettingsCategory(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) {
    return switch (this) {
      _SettingsCategory.general => l10n.general,
      _SettingsCategory.browsing => l10n.browsing,
      _SettingsCategory.commandBar => l10n.commandBar,
      _SettingsCategory.shortcuts => l10n.shortcuts,
      _SettingsCategory.privacy => l10n.privacy,
      _SettingsCategory.information => l10n.information,
    };
  }

  String subtitle(AppLocalizations l10n) {
    return switch (this) {
      _SettingsCategory.general => l10n.appearanceDescription,
      _SettingsCategory.browsing => l10n.chooseSearchAndHomepage,
      _SettingsCategory.commandBar => l10n.commandBarDescription,
      _SettingsCategory.shortcuts => l10n.shortcutsDescription,
      _SettingsCategory.privacy => l10n.privacyDescription,
      _SettingsCategory.information => l10n.informationDescription,
    };
  }
}
