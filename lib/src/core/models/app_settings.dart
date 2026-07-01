import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/localization/app_localizations.dart';

enum SearchEngine {
  google(
      'Google', 'https://www.google.com/search?q=%s', 'https://www.google.com'),
  duckDuckGo(
      'DuckDuckGo', 'https://duckduckgo.com/?q=%s', 'https://duckduckgo.com'),
  bing('Bing', 'https://www.bing.com/search?q=%s', 'https://www.bing.com'),
  brave(
    'Brave Search',
    'https://search.brave.com/search?q=%s',
    'https://search.brave.com',
  );

  const SearchEngine(this.label, this.template, this.homeUrl);

  final String label;
  final String template;
  final String homeUrl;
}

enum NewTabContentMode {
  fubukiStart,
  webPage;
}

enum HomepagePreset {
  selectedSearchEngine,
  google,
  duckDuckGo,
  bing,
  brave,
  custom;

  String resolveUrl({
    required SearchEngine searchEngine,
    required String customUrl,
  }) {
    return switch (this) {
      HomepagePreset.selectedSearchEngine => searchEngine.homeUrl,
      HomepagePreset.google => SearchEngine.google.homeUrl,
      HomepagePreset.duckDuckGo => SearchEngine.duckDuckGo.homeUrl,
      HomepagePreset.bing => SearchEngine.bing.homeUrl,
      HomepagePreset.brave => SearchEngine.brave.homeUrl,
      HomepagePreset.custom => customUrl.trim(),
    };
  }
}

enum AppThemeStyle {
  system,
  light,
  gray,
  dark;
}

enum UiFontFamily {
  system,
  modern,
  japanese,
  serif,
  monospace;
}

enum BrowserShortcutAction {
  openCommandBar,
  newTab,
  closeTab,
  focusAddressBar,
  toggleBookmark,
  reloadPage,
  nextTab,
  previousTab,
  openSettings;
}

enum CommandBarSection {
  commands,
  tabs,
  bookmarks,
  history,
  actions;
}

class ShortcutBinding {
  const ShortcutBinding({
    required this.id,
    required this.key,
    this.useCommandOrControl = false,
    this.shift = false,
    this.alt = false,
  });

  final String id;
  final LogicalKeyboardKey key;
  final bool useCommandOrControl;
  final bool shift;
  final bool alt;

  SingleActivator activator({required bool isMacOS}) {
    return SingleActivator(
      key,
      meta: useCommandOrControl && isMacOS,
      control: useCommandOrControl && !isMacOS,
      shift: shift,
      alt: alt,
    );
  }

  String label(AppLocalizations l10n, {required bool isMacOS}) {
    final parts = <String>[
      if (useCommandOrControl) isMacOS ? 'Cmd' : 'Ctrl',
      if (shift) 'Shift',
      if (alt) 'Alt',
      _keyLabel,
    ];
    return parts.join('+');
  }

  bool matchesKeyEvent(KeyEvent event, {required bool isMacOS}) {
    if (event is! KeyDownEvent) {
      return false;
    }

    if (event.logicalKey != key) {
      return false;
    }

    final keyboard = HardwareKeyboard.instance;
    final commandOrControlPressed =
        isMacOS ? keyboard.isMetaPressed : keyboard.isControlPressed;

    return commandOrControlPressed == useCommandOrControl &&
        keyboard.isShiftPressed == shift &&
        keyboard.isAltPressed == alt;
  }

  String get _keyLabel {
    if (key == LogicalKeyboardKey.tab) {
      return 'Tab';
    }
    if (key == LogicalKeyboardKey.comma) {
      return ',';
    }
    if (key == LogicalKeyboardKey.bracketLeft) {
      return '[';
    }
    if (key == LogicalKeyboardKey.bracketRight) {
      return ']';
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      return 'Left';
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      return 'Right';
    }
    if (key == LogicalKeyboardKey.f5) {
      return 'F5';
    }
    return key.keyLabel.toUpperCase();
  }
}

class ShortcutCatalog {
  const ShortcutCatalog._();

  static const cmdT = ShortcutBinding(
    id: 'cmd_or_ctrl+t',
    key: LogicalKeyboardKey.keyT,
    useCommandOrControl: true,
  );
  static const cmdK = ShortcutBinding(
    id: 'cmd_or_ctrl+k',
    key: LogicalKeyboardKey.keyK,
    useCommandOrControl: true,
  );
  static const cmdN = ShortcutBinding(
    id: 'cmd_or_ctrl+n',
    key: LogicalKeyboardKey.keyN,
    useCommandOrControl: true,
  );
  static const altT = ShortcutBinding(
    id: 'alt+t',
    key: LogicalKeyboardKey.keyT,
    alt: true,
  );
  static const cmdW = ShortcutBinding(
    id: 'cmd_or_ctrl+w',
    key: LogicalKeyboardKey.keyW,
    useCommandOrControl: true,
  );
  static const altW = ShortcutBinding(
    id: 'alt+w',
    key: LogicalKeyboardKey.keyW,
    alt: true,
  );
  static const cmdL = ShortcutBinding(
    id: 'cmd_or_ctrl+l',
    key: LogicalKeyboardKey.keyL,
    useCommandOrControl: true,
  );
  static const cmdD = ShortcutBinding(
    id: 'cmd_or_ctrl+d',
    key: LogicalKeyboardKey.keyD,
    useCommandOrControl: true,
  );
  static const slash = ShortcutBinding(
    id: 'slash',
    key: LogicalKeyboardKey.slash,
  );
  static const cmdR = ShortcutBinding(
    id: 'cmd_or_ctrl+r',
    key: LogicalKeyboardKey.keyR,
    useCommandOrControl: true,
  );
  static const f5 = ShortcutBinding(
    id: 'f5',
    key: LogicalKeyboardKey.f5,
  );
  static const cmdTab = ShortcutBinding(
    id: 'cmd_or_ctrl+tab',
    key: LogicalKeyboardKey.tab,
    useCommandOrControl: true,
  );
  static const cmdShiftTab = ShortcutBinding(
    id: 'cmd_or_ctrl+shift+tab',
    key: LogicalKeyboardKey.tab,
    useCommandOrControl: true,
    shift: true,
  );
  static const cmdBracketRight = ShortcutBinding(
    id: 'cmd_or_ctrl+]',
    key: LogicalKeyboardKey.bracketRight,
    useCommandOrControl: true,
  );
  static const cmdBracketLeft = ShortcutBinding(
    id: 'cmd_or_ctrl+[',
    key: LogicalKeyboardKey.bracketLeft,
    useCommandOrControl: true,
  );
  static const altRight = ShortcutBinding(
    id: 'alt+right',
    key: LogicalKeyboardKey.arrowRight,
    alt: true,
  );
  static const altLeft = ShortcutBinding(
    id: 'alt+left',
    key: LogicalKeyboardKey.arrowLeft,
    alt: true,
  );
  static const cmdComma = ShortcutBinding(
    id: 'cmd_or_ctrl+,',
    key: LogicalKeyboardKey.comma,
    useCommandOrControl: true,
  );
  static const altComma = ShortcutBinding(
    id: 'alt+,',
    key: LogicalKeyboardKey.comma,
    alt: true,
  );

  static const Map<String, ShortcutBinding> bindingsById = {
    'cmd_or_ctrl+k': cmdK,
    'cmd_or_ctrl+t': cmdT,
    'cmd_or_ctrl+n': cmdN,
    'alt+t': altT,
    'cmd_or_ctrl+w': cmdW,
    'alt+w': altW,
    'cmd_or_ctrl+l': cmdL,
    'cmd_or_ctrl+d': cmdD,
    'slash': slash,
    'cmd_or_ctrl+r': cmdR,
    'f5': f5,
    'cmd_or_ctrl+tab': cmdTab,
    'cmd_or_ctrl+shift+tab': cmdShiftTab,
    'cmd_or_ctrl+]': cmdBracketRight,
    'cmd_or_ctrl+[': cmdBracketLeft,
    'alt+right': altRight,
    'alt+left': altLeft,
    'cmd_or_ctrl+,': cmdComma,
    'alt+,': altComma,
  };

  static const Map<BrowserShortcutAction, List<ShortcutBinding>> options = {
    BrowserShortcutAction.openCommandBar: [cmdK],
    BrowserShortcutAction.newTab: [cmdT, cmdN, altT],
    BrowserShortcutAction.closeTab: [cmdW, altW],
    BrowserShortcutAction.focusAddressBar: [cmdL, slash],
    BrowserShortcutAction.toggleBookmark: [cmdD],
    BrowserShortcutAction.reloadPage: [cmdR, f5],
    BrowserShortcutAction.nextTab: [cmdTab, cmdBracketRight, altRight],
    BrowserShortcutAction.previousTab: [cmdShiftTab, cmdBracketLeft, altLeft],
    BrowserShortcutAction.openSettings: [cmdComma, altComma],
  };

  static ShortcutBinding resolve(
    BrowserShortcutAction action,
    String? id,
  ) {
    final available = options[action]!;
    final binding = bindingsById[id];
    if (binding != null && available.any((item) => item.id == binding.id)) {
      return binding;
    }
    return available.first;
  }

  static Map<BrowserShortcutAction, String> defaults() {
    return {
      for (final entry in options.entries) entry.key: entry.value.first.id,
    };
  }
}

class AppSettings {
  static const int defaultCommandBarMaxResults = 18;

  const AppSettings({
    required this.searchEngine,
    required this.homepage,
    required this.newTabContentMode,
    required this.homepagePreset,
    required this.themeStyle,
    required this.localeMode,
    required this.uiFontFamily,
    required this.useVerticalTabs,
    required this.downloadDirectoryPath,
    required this.shortcutBindings,
    required this.commandBarSectionVisibility,
    required this.commandBarMaxResults,
  });

  final SearchEngine searchEngine;
  final String homepage;
  final NewTabContentMode newTabContentMode;
  final HomepagePreset homepagePreset;
  final AppThemeStyle themeStyle;
  final AppLocaleMode localeMode;
  final UiFontFamily uiFontFamily;
  final bool useVerticalTabs;
  final String? downloadDirectoryPath;
  final Map<BrowserShortcutAction, String> shortcutBindings;
  final Map<CommandBarSection, bool> commandBarSectionVisibility;
  final int commandBarMaxResults;

  factory AppSettings.defaults() {
    return AppSettings(
      searchEngine: SearchEngine.duckDuckGo,
      homepage: 'https://duckduckgo.com',
      newTabContentMode: NewTabContentMode.fubukiStart,
      homepagePreset: HomepagePreset.selectedSearchEngine,
      themeStyle: AppThemeStyle.system,
      localeMode: AppLocaleMode.system,
      uiFontFamily: UiFontFamily.system,
      useVerticalTabs: false,
      downloadDirectoryPath: null,
      shortcutBindings: ShortcutCatalog.defaults(),
      commandBarSectionVisibility: _defaultCommandBarSectionVisibility(),
      commandBarMaxResults: defaultCommandBarMaxResults,
    );
  }

  AppSettings copyWith({
    SearchEngine? searchEngine,
    String? homepage,
    NewTabContentMode? newTabContentMode,
    HomepagePreset? homepagePreset,
    AppThemeStyle? themeStyle,
    AppLocaleMode? localeMode,
    UiFontFamily? uiFontFamily,
    bool? useVerticalTabs,
    Object? downloadDirectoryPath = _sentinel,
    Map<BrowserShortcutAction, String>? shortcutBindings,
    Map<CommandBarSection, bool>? commandBarSectionVisibility,
    int? commandBarMaxResults,
  }) {
    return AppSettings(
      searchEngine: searchEngine ?? this.searchEngine,
      homepage: homepage ?? this.homepage,
      newTabContentMode: newTabContentMode ?? this.newTabContentMode,
      homepagePreset: homepagePreset ?? this.homepagePreset,
      themeStyle: themeStyle ?? this.themeStyle,
      localeMode: localeMode ?? this.localeMode,
      uiFontFamily: uiFontFamily ?? this.uiFontFamily,
      useVerticalTabs: useVerticalTabs ?? this.useVerticalTabs,
      downloadDirectoryPath: identical(downloadDirectoryPath, _sentinel)
          ? this.downloadDirectoryPath
          : downloadDirectoryPath as String?,
      shortcutBindings: shortcutBindings ??
          Map<BrowserShortcutAction, String>.from(this.shortcutBindings),
      commandBarSectionVisibility: _normalizeCommandBarSectionVisibility(
        commandBarSectionVisibility ?? this.commandBarSectionVisibility,
      ),
      commandBarMaxResults: _normalizeCommandBarMaxResults(
        commandBarMaxResults ?? this.commandBarMaxResults,
      ),
    );
  }

  ShortcutBinding bindingFor(BrowserShortcutAction action) {
    return ShortcutCatalog.resolve(action, shortcutBindings[action]);
  }

  bool isCommandBarSectionEnabled(CommandBarSection section) {
    return commandBarSectionVisibility[section] ?? true;
  }

  List<CommandBarSection> get enabledCommandBarSections {
    return [
      for (final section in CommandBarSection.values)
        if (isCommandBarSectionEnabled(section)) section,
    ];
  }

  AppSettings copyWithCommandBarSectionEnabled(
    CommandBarSection section,
    bool isEnabled,
  ) {
    final nextVisibility = {
      for (final item in CommandBarSection.values)
        item: commandBarSectionVisibility[item] ?? true,
    };
    nextVisibility[section] = isEnabled;
    if (!nextVisibility.values.any((value) => value)) {
      nextVisibility[section] = true;
    }

    return copyWith(
      commandBarSectionVisibility: nextVisibility,
    );
  }

  bool get usesFubukiStart =>
      newTabContentMode == NewTabContentMode.fubukiStart;

  String get resolvedHomepageUrl => homepagePreset.resolveUrl(
        searchEngine: searchEngine,
        customUrl: homepage,
      );

  ThemeMode get legacyThemeMode => switch (themeStyle) {
        AppThemeStyle.dark => ThemeMode.dark,
        _ => ThemeMode.light,
      };

  Map<String, Object?> toMap() {
    return {
      'search_engine': searchEngine.name,
      'homepage': homepage,
      'new_tab_content_mode': newTabContentMode.name,
      'homepage_preset': homepagePreset.name,
      'theme_mode': legacyThemeMode.name,
      'theme_style': themeStyle.name,
      'locale_code': localeMode.name,
      'ui_font_family': uiFontFamily.name,
      'vertical_tabs': useVerticalTabs ? 1 : 0,
      'download_directory_path': downloadDirectoryPath,
      'shortcut_bindings': jsonEncode(
        {
          for (final entry in shortcutBindings.entries)
            entry.key.name: entry.value,
        },
      ),
      'command_bar_section_visibility': jsonEncode(
        {
          for (final entry in commandBarSectionVisibility.entries)
            entry.key.name: entry.value,
        },
      ),
      'command_bar_max_results': commandBarMaxResults,
    };
  }

  factory AppSettings.fromMap(Map<String, Object?> map) {
    final defaults = AppSettings.defaults();
    final decodedBindings = _decodeShortcutBindings(
      map['shortcut_bindings'] as String?,
    );
    final decodedCommandBarVisibility = _decodeCommandBarSectionVisibility(
      map['command_bar_section_visibility'] as String?,
    );

    final searchEngine = SearchEngine.values.firstWhere(
      (item) => item.name == map['search_engine'],
      orElse: () => defaults.searchEngine,
    );

    return AppSettings(
      searchEngine: searchEngine,
      homepage: map['homepage'] as String? ?? defaults.homepage,
      newTabContentMode: NewTabContentMode.values.firstWhere(
        (item) => item.name == map['new_tab_content_mode'],
        orElse: () => defaults.newTabContentMode,
      ),
      homepagePreset: HomepagePreset.values.firstWhere(
        (item) => item.name == map['homepage_preset'],
        orElse: () => defaults.homepagePreset,
      ),
      themeStyle: AppThemeStyle.values.firstWhere(
        (item) => item.name == map['theme_style'],
        orElse: () {
          final legacyMode = ThemeMode.values.firstWhere(
            (item) => item.name == map['theme_mode'],
            orElse: () => ThemeMode.system,
          );
          return switch (legacyMode) {
            ThemeMode.dark => AppThemeStyle.dark,
            ThemeMode.light => AppThemeStyle.light,
            ThemeMode.system => AppThemeStyle.system,
          };
        },
      ),
      localeMode: AppLocaleMode.values.firstWhere(
        (item) => item.name == map['locale_code'],
        orElse: () => defaults.localeMode,
      ),
      uiFontFamily: UiFontFamily.values.firstWhere(
        (item) => item.name == map['ui_font_family'],
        orElse: () => defaults.uiFontFamily,
      ),
      useVerticalTabs:
          _readBool(map['vertical_tabs']) ?? defaults.useVerticalTabs,
      downloadDirectoryPath:
          _readNullableString(map['download_directory_path']) ??
              defaults.downloadDirectoryPath,
      shortcutBindings: {
        ...defaults.shortcutBindings,
        ...decodedBindings,
      },
      commandBarSectionVisibility: _normalizeCommandBarSectionVisibility({
        ...defaults.commandBarSectionVisibility,
        ...decodedCommandBarVisibility,
      }),
      commandBarMaxResults: _normalizeCommandBarMaxResults(
        _readPositiveInt(map['command_bar_max_results']) ??
            defaults.commandBarMaxResults,
      ),
    );
  }

  static Map<CommandBarSection, bool> _defaultCommandBarSectionVisibility() {
    return {
      for (final section in CommandBarSection.values) section: true,
    };
  }

  static Map<CommandBarSection, bool> _normalizeCommandBarSectionVisibility(
    Map<CommandBarSection, bool> raw,
  ) {
    final normalized = <CommandBarSection, bool>{
      for (final section in CommandBarSection.values)
        section: raw[section] ?? true,
    };
    if (!normalized.values.any((value) => value)) {
      return _defaultCommandBarSectionVisibility();
    }
    return normalized;
  }

  static int _normalizeCommandBarMaxResults(int value) {
    return value > 0 ? value : defaultCommandBarMaxResults;
  }

  static bool? _readBool(Object? value) {
    if (value is int) {
      return value != 0;
    }
    return null;
  }

  static String? _readNullableString(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _readPositiveInt(Object? value) {
    if (value is int && value > 0) {
      return value;
    }
    return null;
  }

  static Map<BrowserShortcutAction, String> _decodeShortcutBindings(
    String? raw,
  ) {
    if (raw == null || raw.isEmpty) {
      return <BrowserShortcutAction, String>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <BrowserShortcutAction, String>{};
      }
      final result = <BrowserShortcutAction, String>{};
      for (final entry in decoded.entries) {
        final action = BrowserShortcutAction.values.where(
          (item) => item.name == entry.key,
        );
        if (action.isEmpty || entry.value is! String) {
          continue;
        }
        result[action.first] = entry.value as String;
      }
      return result;
    } catch (_) {
      return <BrowserShortcutAction, String>{};
    }
  }

  static Map<CommandBarSection, bool> _decodeCommandBarSectionVisibility(
    String? raw,
  ) {
    if (raw == null || raw.isEmpty) {
      return <CommandBarSection, bool>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <CommandBarSection, bool>{};
      }
      final result = <CommandBarSection, bool>{};
      for (final entry in decoded.entries) {
        final section = CommandBarSection.values.where(
          (item) => item.name == entry.key,
        );
        if (section.isEmpty || entry.value is! bool) {
          continue;
        }
        result[section.first] = entry.value as bool;
      }
      return result;
    } catch (_) {
      return <CommandBarSection, bool>{};
    }
  }
}

const Object _sentinel = Object();
