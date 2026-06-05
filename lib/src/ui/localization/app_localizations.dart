import 'package:flutter/material.dart';

enum AppLocaleMode {
  system,
  japanese,
  english;

  Locale? get locale => switch (this) {
        AppLocaleMode.system => null,
        AppLocaleMode.japanese => const Locale('ja'),
        AppLocaleMode.english => const Locale('en'),
      };
}

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final localizations = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    return localizations ?? AppLocalizations(const Locale('en'));
  }

  bool get isJapanese => locale.languageCode == 'ja';

  String get appTitle => isJapanese ? 'Fubuki Browser' : 'Fubuki Browser';
  String get settings => isJapanese ? '設定' : 'Settings';
  String get version => isJapanese ? 'バージョン' : 'Version';
  String get browsing => isJapanese ? 'ブラウジング' : 'Browsing';
  String get appearance => isJapanese ? '外観' : 'Appearance';
  String get data => isJapanese ? 'データ' : 'Data';
  String get language => isJapanese ? '言語' : 'Language';
  String get shortcuts => isJapanese ? 'ショートカット' : 'Shortcuts';
  String get font => isJapanese ? 'UIフォント' : 'UI font';
  String get verticalTabs => isJapanese ? '垂直タブ' : 'Vertical tabs';
  String get grayMode => isJapanese ? 'グレーモード' : 'Gray mode';
  String get earlyAccess => isJapanese ? 'Early Access' : 'Early Access';
  String get adblock => isJapanese ? '簡易Adblock' : 'Simple Adblock';
  String get library => isJapanese ? 'ライブラリ' : 'Library';
  String get bookmarks => isJapanese ? 'ブックマーク' : 'Bookmarks';
  String get history => isJapanese ? '履歴' : 'History';
  String get searchTheWeb => isJapanese ? 'Web を検索' : 'Search the web';
  String get searchOrEnterAddress =>
      isJapanese ? '検索またはアドレスを入力' : 'Search or enter address';
  String get back => isJapanese ? '戻る' : 'Back';
  String get forward => isJapanese ? '進む' : 'Forward';
  String get reload => isJapanese ? '再読み込み' : 'Reload';
  String get menu => isJapanese ? 'メニュー' : 'Menu';
  String get pageLoadFailed =>
      isJapanese ? 'ページを読み込めませんでした' : 'This page could not be loaded';
  String get tryAnotherAddress => isJapanese
      ? 'アドレスを確認して再読み込みしてください'
      : 'Check the address and try reloading.';
  String get openNewTabAction => isJapanese ? '新しいタブを開く' : 'Open new tab';
  String get save => isJapanese ? '保存' : 'Save';
  String get saveHomepage => isJapanese ? 'ホームページを保存' : 'Save homepage';
  String get homepageUrl => isJapanese ? 'ホームページ URL' : 'Homepage URL';
  String get defaultSearchEngine =>
      isJapanese ? '既定の検索エンジン' : 'Default search engine';
  String get clearHistory => isJapanese ? '履歴を消去' : 'Clear history';
  String get clearHistoryQuestion =>
      isJapanese ? '履歴を消去しますか？' : 'Clear history?';
  String get clearHistoryDescription => isJapanese
      ? 'アプリに保存されている閲覧履歴をすべて削除します。'
      : 'This removes all stored browsing history from the app.';
  String get cancel => isJapanese ? 'キャンセル' : 'Cancel';
  String get clear => isJapanese ? '消去' : 'Clear';
  String get browsingHistoryCleared =>
      isJapanese ? '閲覧履歴を消去しました。' : 'Browsing history cleared.';
  String get openVersionScreen =>
      isJapanese ? 'バージョン画面を開く' : 'Open version screen';
  String get currentBuildAndRuntime =>
      isJapanese ? '現在のビルドとランタイム情報' : 'Current build and runtime details';
  String get chooseSearchAndHomepage => isJapanese
      ? '検索の解決方法と新しいセッションの開始先を選択します。'
      : 'Choose how searches resolve and where a fresh session begins.';
  String get appearanceDescription => isJapanese
      ? 'テーマ、言語、フォント、タブ配置を調整します。'
      : 'Adjust theme, language, font, and tab layout.';
  String get shortcutsDescription => isJapanese
      ? '主要アクションのキー割り当てを変更できます。'
      : 'Customize key bindings for common browser actions.';
  String get adblockDescription => isJapanese
      ? '既知の広告要素の非表示と一部の広告遷移を抑制します。既定では無効です。'
      : 'Hide known ad elements and block some ad navigations. Disabled by default.';
  String get dataDescription => isJapanese
      ? '保存済みブックマークは残したまま、閲覧データを初期化します。'
      : 'Reset local browsing records without affecting saved bookmarks.';
  String get versionDescription => isJapanese
      ? 'アプリのバージョン、ランタイム、現在の設定を確認します。'
      : 'Check the current app version, runtime details, and active configuration.';
  String get keepReadable => isJapanese
      ? 'ライト、グレー、ダークを切り替えて見やすさを調整します。'
      : 'Switch between light, gray, and dark looks for better readability.';
  String get system => isJapanese ? 'システム' : 'System';
  String get light => isJapanese ? 'ライト' : 'Light';
  String get dark => isJapanese ? 'ダーク' : 'Dark';
  String get gray => isJapanese ? 'グレー' : 'Gray';
  String get enabled => isJapanese ? '有効' : 'Enabled';
  String get disabled => isJapanese ? '無効' : 'Disabled';
  String get application => isJapanese ? 'アプリケーション' : 'Application';
  String get activeSettings => isJapanese ? '現在の設定' : 'Active settings';
  String get runtime => isJapanese ? 'ランタイム' : 'Runtime';
  String get package => isJapanese ? 'パッケージ' : 'Package';
  String get searchEngine => isJapanese ? '検索エンジン' : 'Search engine';
  String get themeMode => isJapanese ? 'テーマ' : 'Theme';
  String get homepage => isJapanese ? 'ホームページ' : 'Homepage';
  String get newTabExperience =>
      isJapanese ? '新規タブの表示内容' : 'New tab experience';
  String get fubukiStart => isJapanese ? 'Fubuki Start' : 'Fubuki Start';
  String get webPage => isJapanese ? 'Webページ' : 'Web page';
  String get homepageSource => isJapanese ? 'Webページの既定値' : 'Default web page';
  String get useSelectedSearchEngine =>
      isJapanese ? '選択中の検索エンジン' : 'Use selected search engine';
  String get customUrl => isJapanese ? 'カスタムURL' : 'Custom URL';
  String get startModeDescription => isJapanese
      ? '新規タブで Fubuki 独自のスタート画面を開きます。'
      : 'Open the Fubuki start surface when creating a new tab.';
  String get webModeDescription => isJapanese
      ? '新規タブで指定した Web ページを直接開きます。'
      : 'Open a chosen web page directly when creating a new tab.';
  String get homepageHint =>
      isJapanese ? '任意の URL を入力できます' : 'You can enter any URL here';
  String get ambientAppearanceDescription => isJapanese
      ? '周囲に溶け込むような柔らかいコントラストに調整します。'
      : 'Tune the interface toward softer contrast and a more ambient feel.';
  String get currentBuildConfiguration => isJapanese
      ? 'このデスクトップアプリの現在のビルドとランタイム構成です。'
      : 'Current build and runtime configuration for this desktop app.';
  String get engine => isJapanese ? 'エンジン' : 'Engine';
  String get extensionPolicy => isJapanese ? '拡張機能ポリシー' : 'Extension policy';
  String get extensionDisabled => isJapanese
      ? 'Chrome 拡張機能のインストールは無効'
      : 'Chrome extension installation disabled';
  String get adblockStatusOn =>
      isJapanese ? '簡易Adblock: 有効' : 'Adblock: enabled';
  String get adblockStatusOff =>
      isJapanese ? '簡易Adblock: 無効' : 'Adblock: disabled';
  String get newTab => isJapanese ? '新しいタブ' : 'New tab';

  String tabLabel(int index) =>
      isJapanese ? 'タブ ${index + 1}' : 'Tab ${index + 1}';

  String localeLabel(AppLocaleMode mode) => switch (mode) {
        AppLocaleMode.system => system,
        AppLocaleMode.japanese => '日本語',
        AppLocaleMode.english => 'English',
      };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (item) => item.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
