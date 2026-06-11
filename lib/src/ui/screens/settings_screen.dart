import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_version.dart';
import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import '../localization/app_localizations.dart';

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
  static const double _desktopContentMaxWidth = 1120;
  static const double _sectionSpacing = 18;
  static const double _macHeaderTopInset = 18;
  static const double _horizontalPadding = 20;

  late final TextEditingController _homepageController;
  late final FocusNode _homepageFocusNode;
  late final FocusNode _categoryMenuFocusNode;

  String? _lastSyncedHomepage;
  _SettingsCategory _selectedCategory = _SettingsCategory.browsing;

  @override
  void initState() {
    super.initState();

    final settings =
        context.read<BrowserController>().settings ?? AppSettings.defaults();

    _lastSyncedHomepage = settings.homepage;
    _homepageController = TextEditingController(text: settings.homepage);
    _homepageFocusNode = FocusNode();
    _categoryMenuFocusNode = FocusNode(debugLabel: 'settings-category-menu');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _categoryMenuFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _homepageController.dispose();
    _homepageFocusNode.dispose();
    _categoryMenuFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();
    final l10n = AppLocalizations.of(context);
    final isMacOS = Platform.isMacOS;

    if (!_homepageFocusNode.hasFocus &&
        _lastSyncedHomepage != settings.homepage) {
      _lastSyncedHomepage = settings.homepage;
      _homepageController.value = TextEditingValue(
        text: settings.homepage,
        selection: TextSelection.collapsed(offset: settings.homepage.length),
      );
    }

    final categories = _buildCategoryDefinitions(
      controller: controller,
      settings: settings,
      l10n: l10n,
      isMacOS: isMacOS,
    );
    final selected = categories.firstWhere(
      (category) => category.type == _selectedCategory,
      orElse: () => categories.first,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        toolbarHeight: isMacOS ? 76 : kToolbarHeight,
        leadingWidth: isMacOS ? 84 : null,
        titleSpacing: isMacOS ? 8 : null,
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
            constraints: const BoxConstraints(
              maxWidth: _desktopContentMaxWidth,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 860;
                final navigationWidth = compact ? 208.0 : 248.0;

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    isMacOS ? 12 : 8,
                    _horizontalPadding,
                    28,
                  ),
                  child: Column(
                    children: [
                      if (widget.showHero) ...[
                        const _SettingsHero(),
                        const SizedBox(height: _sectionSpacing),
                      ],
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: navigationWidth,
                              child: _SettingsCategoryMenu(
                                focusNode: _categoryMenuFocusNode,
                                categories: categories,
                                selectedCategory: _selectedCategory,
                                onSelected: _selectCategory,
                                onMoveSelection: (delta) {
                                  _moveCategorySelection(categories, delta);
                                },
                                onAdvanceFocus: () {
                                  FocusScope.of(context).nextFocus();
                                },
                              ),
                            ),
                            const SizedBox(width: _sectionSpacing),
                            Expanded(
                              child: _SettingsDetailPane(
                                title: selected.title,
                                description: selected.description,
                                child: selected.content,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<_SettingsCategoryDefinition> _buildCategoryDefinitions({
    required BrowserController controller,
    required AppSettings settings,
    required AppLocalizations l10n,
    required bool isMacOS,
  }) {
    return [
      _SettingsCategoryDefinition(
        type: _SettingsCategory.browsing,
        icon: Icons.travel_explore_rounded,
        title: l10n.browsing,
        description: l10n.chooseSearchAndHomepage,
        content: _buildBrowsingContent(controller, settings, l10n),
      ),
      _SettingsCategoryDefinition(
        type: _SettingsCategory.appearance,
        icon: Icons.palette_outlined,
        title: l10n.appearance,
        description: l10n.ambientAppearanceDescription,
        content: _buildAppearanceContent(controller, settings, l10n),
      ),
      _SettingsCategoryDefinition(
        type: _SettingsCategory.shortcuts,
        icon: Icons.keyboard_command_key_rounded,
        title: l10n.shortcuts,
        description: l10n.shortcutsDescription,
        content: _buildShortcutsContent(controller, settings, l10n, isMacOS),
      ),
      _SettingsCategoryDefinition(
        type: _SettingsCategory.data,
        icon: Icons.storage_rounded,
        title: l10n.data,
        description: l10n.dataDescription,
        content: _buildDataContent(controller, l10n),
      ),
      _SettingsCategoryDefinition(
        type: _SettingsCategory.version,
        icon: Icons.info_outline_rounded,
        title: l10n.version,
        description: l10n.versionDescription,
        content: const _VersionPane(),
      ),
    ];
  }

  void _selectCategory(_SettingsCategory category) {
    if (_selectedCategory == category) {
      return;
    }
    setState(() {
      _selectedCategory = category;
    });
  }

  void _moveCategorySelection(
    List<_SettingsCategoryDefinition> categories,
    int delta,
  ) {
    final currentIndex = categories.indexWhere(
      (category) => category.type == _selectedCategory,
    );
    final safeCurrentIndex = currentIndex == -1 ? 0 : currentIndex;
    final nextIndex =
        (safeCurrentIndex + delta + categories.length) % categories.length;
    _selectCategory(categories[nextIndex].type);
  }

  Widget _buildBrowsingContent(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return _SettingsCard(
      title: l10n.browsing,
      description: l10n.chooseSearchAndHomepage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<SearchEngine>(
            initialValue: settings.searchEngine,
            isExpanded: true,
            borderRadius: BorderRadius.circular(18),
            decoration: _fieldDecoration(l10n.defaultSearchEngine),
            items: SearchEngine.values
                .map(
                  (engine) => DropdownMenuItem<SearchEngine>(
                    value: engine,
                    child: Text(engine.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              controller.updateSettings(settings.copyWith(searchEngine: value));
            },
          ),
          const SizedBox(height: 18),
          Text(
            l10n.newTabExperience,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<NewTabContentMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<NewTabContentMode>(
                  value: NewTabContentMode.fubukiStart,
                  label: Text(l10n.fubukiStart),
                ),
                ButtonSegment<NewTabContentMode>(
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
          const SizedBox(height: 10),
          Text(
            settings.newTabContentMode == NewTabContentMode.fubukiStart
                ? l10n.startModeDescription
                : l10n.webModeDescription,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          if (settings.newTabContentMode == NewTabContentMode.webPage) ...[
            const SizedBox(height: 18),
            DropdownButtonFormField<HomepagePreset>(
              initialValue: settings.homepagePreset,
              isExpanded: true,
              borderRadius: BorderRadius.circular(18),
              decoration: _fieldDecoration(l10n.homepageSource),
              items: HomepagePreset.values
                  .map(
                    (preset) => DropdownMenuItem<HomepagePreset>(
                      value: preset,
                      child: Text(_homepagePresetLabel(l10n, preset)),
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
              focusNode: _homepageFocusNode,
              decoration: _fieldDecoration(
                settings.homepagePreset == HomepagePreset.custom
                    ? l10n.homepageUrl
                    : l10n.homepageHint,
              ),
              enabled: settings.homepagePreset == HomepagePreset.custom,
              onFieldSubmitted: (value) {
                final trimmedValue = value.trim();
                _lastSyncedHomepage = trimmedValue;
                controller.updateSettings(
                  settings.copyWith(homepage: trimmedValue),
                );
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: settings.homepagePreset == HomepagePreset.custom
                    ? () {
                        final trimmedValue = _homepageController.text.trim();
                        _lastSyncedHomepage = trimmedValue;
                        controller.updateSettings(
                          settings.copyWith(homepage: trimmedValue),
                        );
                      }
                    : null,
                child: Text(l10n.saveHomepage),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAppearanceContent(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    return _SettingsCard(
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
            isExpanded: true,
            borderRadius: BorderRadius.circular(18),
            decoration: _fieldDecoration(l10n.language),
            items: AppLocaleMode.values
                .map(
                  (localeMode) => DropdownMenuItem<AppLocaleMode>(
                    value: localeMode,
                    child: Text(l10n.localeLabel(localeMode)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              controller.updateSettings(settings.copyWith(localeMode: value));
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<UiFontFamily>(
            initialValue: settings.uiFontFamily,
            isExpanded: true,
            borderRadius: BorderRadius.circular(18),
            decoration: _fieldDecoration(l10n.font),
            items: UiFontFamily.values
                .map(
                  (family) => DropdownMenuItem<UiFontFamily>(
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
    );
  }

  Widget _buildShortcutsContent(
    BrowserController controller,
    AppSettings settings,
    AppLocalizations l10n,
    bool isMacOS,
  ) {
    return _SettingsCard(
      title: l10n.shortcuts,
      description: l10n.shortcutsDescription,
      child: Column(
        children: BrowserShortcutAction.values.map((action) {
          final binding = settings.bindingFor(action);
          final options = ShortcutCatalog.options[action]!;

          return _ShortcutSettingRow(
            label: _shortcutActionLabel(l10n, action),
            value: binding.id,
            items: options.map<DropdownMenuItem<String>>((option) {
              return DropdownMenuItem<String>(
                value: option.id,
                child: Text(option.label(l10n, isMacOS: isMacOS)),
              );
            }).toList(),
            onChanged: (value) {
              controller.updateSettings(
                settings.copyWith(
                  shortcutBindings: {
                    ...settings.shortcutBindings,
                    action: value,
                  },
                ),
              );
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDataContent(
    BrowserController controller,
    AppLocalizations l10n,
  ) {
    return _SettingsCard(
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

            if (shouldDelete != true || !mounted) {
              return;
            }

            final messenger = ScaffoldMessenger.of(context);
            await controller.clearHistory();
            if (!mounted) {
              return;
            }

            messenger.showSnackBar(
              SnackBar(content: Text(l10n.browsingHistoryCleared)),
            );
          },
          icon: const Icon(Icons.delete_sweep_rounded),
          label: Text(l10n.clearHistory),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    final colorScheme = Theme.of(context).colorScheme;

    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: colorScheme.surfaceContainerLow.withValues(alpha: 0.75),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: colorScheme.primary,
          width: 1.4,
        ),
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
    return _fontValueLabel(l10n, family);
  }

  String _fontValueLabel(AppLocalizations l10n, UiFontFamily family) {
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
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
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

enum _SettingsCategory {
  browsing,
  appearance,
  shortcuts,
  data,
  version,
}

class _SettingsCategoryDefinition {
  const _SettingsCategoryDefinition({
    required this.type,
    required this.icon,
    required this.title,
    required this.description,
    required this.content,
  });

  final _SettingsCategory type;
  final IconData icon;
  final String title;
  final String description;
  final Widget content;
}

class _SettingsCategoryMenu extends StatelessWidget {
  const _SettingsCategoryMenu({
    required this.focusNode,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
    required this.onMoveSelection,
    required this.onAdvanceFocus,
  });

  final FocusNode focusNode;
  final List<_SettingsCategoryDefinition> categories;
  final _SettingsCategory selectedCategory;
  final ValueChanged<_SettingsCategory> onSelected;
  final ValueChanged<int> onMoveSelection;
  final VoidCallback onAdvanceFocus;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Focus(
      focusNode: focusNode,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          onMoveSelection(1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          onMoveSelection(-1);
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter ||
            event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.arrowRight) {
          onAdvanceFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Material(
        color: colorScheme.surface.withValues(alpha: 0.9),
        elevation: 1,
        shadowColor: colorScheme.shadow.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.68),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppLocalizations.of(context).settings,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return _SettingsCategoryButton(
                      title: category.title,
                      icon: category.icon,
                      selected: category.type == selectedCategory,
                      onTap: () {
                        onSelected(category.type);
                        focusNode.requestFocus();
                      },
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemCount: categories.length,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCategoryButton extends StatelessWidget {
  const _SettingsCategoryButton({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer.withValues(alpha: 0.86)
              : colorScheme.surfaceContainerLow.withValues(alpha: 0.46),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.34)
                : colorScheme.outlineVariant.withValues(alpha: 0.34),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color:
                  selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsDetailPane extends StatelessWidget {
  const _SettingsDetailPane({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 18),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionPane extends StatelessWidget {
  const _VersionPane();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VersionInfoCard(),
        SizedBox(height: 20),
        _VersionFooter(),
      ],
    );
  }
}

class _VersionInfoCard extends StatelessWidget {
  const _VersionInfoCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return _SettingsCard(
      title: l10n.version,
      description: l10n.versionDescription,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _VersionRow(label: l10n.application, value: l10n.appTitle),
          const SizedBox(height: 12),
          _VersionRow(label: l10n.version, value: AppVersion.versionName),
          const SizedBox(height: 12),
          _VersionRow(
            label: l10n.runtime,
            value: l10n.engine,
          ),
          const SizedBox(height: 12),
          _VersionRow(
            label: l10n.extensionPolicy,
            value: l10n.extensionDisabled,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.currentBuildConfiguration,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 180,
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
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  static const String _logoAsset = 'assets/branding/Fubuki Logo.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    colorScheme.surfaceContainerHigh.withValues(alpha: 0.9),
                    colorScheme.surfaceContainerLowest.withValues(alpha: 0.8),
                  ]
                : [
                    colorScheme.surfaceContainerLow.withValues(alpha: 0.95),
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: isDark ? 0.2 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                _logoAsset,
                width: 20,
                height: 20,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              Text(
                'v${AppVersion.versionName}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.15,
                ),
              ),
            ],
          ),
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

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(26),
      side: BorderSide(
        color: colorScheme.outlineVariant.withValues(alpha: 0.68),
      ),
    );

    return Material(
      color: colorScheme.surface.withValues(alpha: 0.9),
      shape: shape,
      clipBehavior: Clip.antiAlias,
      shadowColor: colorScheme.shadow.withValues(alpha: 0.04),
      elevation: 1,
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

class _ShortcutSettingRow extends StatelessWidget {
  const _ShortcutSettingRow({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useHorizontalLayout = constraints.maxWidth >= 480;

          final labelWidget = Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          );

          final dropdown = DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            borderRadius: BorderRadius.circular(16),
            decoration: InputDecoration(
              filled: true,
              fillColor:
                  colorScheme.surfaceContainerLow.withValues(alpha: 0.75),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: colorScheme.primary,
                  width: 1.4,
                ),
              ),
            ),
            items: items,
            onChanged: (newValue) {
              if (newValue == null) {
                return;
              }

              onChanged(newValue);
            },
          );

          if (!useHorizontalLayout) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelWidget,
                const SizedBox(height: 8),
                dropdown,
              ],
            );
          }

          return Row(
            children: [
              Expanded(
                child: labelWidget,
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 220,
                child: dropdown,
              ),
            ],
          );
        },
      ),
    );
  }
}
