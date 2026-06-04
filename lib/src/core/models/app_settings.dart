import 'package:flutter/material.dart';

enum SearchEngine {
  google('Google', 'https://www.google.com/search?q=%s'),
  duckDuckGo('DuckDuckGo', 'https://duckduckgo.com/?q=%s'),
  bing('Bing', 'https://www.bing.com/search?q=%s'),
  brave('Brave Search', 'https://search.brave.com/search?q=%s');

  const SearchEngine(this.label, this.template);

  final String label;
  final String template;
}

class AppSettings {
  const AppSettings({
    required this.searchEngine,
    required this.homepage,
    required this.themeMode,
  });

  final SearchEngine searchEngine;
  final String homepage;
  final ThemeMode themeMode;

  factory AppSettings.defaults() {
    return const AppSettings(
      searchEngine: SearchEngine.duckDuckGo,
      homepage: 'https://duckduckgo.com',
      themeMode: ThemeMode.light,
    );
  }

  AppSettings copyWith({
    SearchEngine? searchEngine,
    String? homepage,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      searchEngine: searchEngine ?? this.searchEngine,
      homepage: homepage ?? this.homepage,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'search_engine': searchEngine.name,
      'homepage': homepage,
      'theme_mode': themeMode.name,
    };
  }

  factory AppSettings.fromMap(Map<String, Object?> map) {
    return AppSettings(
      searchEngine: SearchEngine.values.firstWhere(
        (item) => item.name == map['search_engine'],
        orElse: () => SearchEngine.duckDuckGo,
      ),
      homepage: map['homepage'] as String? ?? AppSettings.defaults().homepage,
      themeMode: ThemeMode.values.firstWhere(
        (item) => item.name == map['theme_mode'],
        orElse: () => ThemeMode.system,
      ),
    );
  }
}
