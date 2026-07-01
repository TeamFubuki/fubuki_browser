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
  String get general => isJapanese ? '一般' : 'General';
  String get information => isJapanese ? '情報' : 'Information';
  String get version => isJapanese ? 'バージョン' : 'Version';
  String get browsing => isJapanese ? 'ブラウジング' : 'Browsing';
  String get appearance => isJapanese ? '外観' : 'Appearance';
  String get data => isJapanese ? 'データ' : 'Data';
  String get language => isJapanese ? '言語' : 'Language';
  String get shortcuts => isJapanese ? 'ショートカット' : 'Shortcuts';
  String get font => isJapanese ? 'UIフォント' : 'UI font';
  String get verticalTabs => isJapanese ? '垂直タブ' : 'Vertical tabs';
  String get grayMode => isJapanese ? 'グレーモード' : 'Gray mode';
  String get library => isJapanese ? 'ライブラリ' : 'Library';
  String get bookmarks => isJapanese ? 'ブックマーク' : 'Bookmarks';
  String get history => isJapanese ? '履歴' : 'History';
  String get bookmarkSaved => isJapanese ? 'ブックマークに保存しました。' : 'Bookmark saved.';
  String get bookmarkRemoved =>
      isJapanese ? 'ブックマークを削除しました。' : 'Bookmark removed.';
  String get commandBar => isJapanese ? 'Command Bar' : 'Command Bar';
  String get commandBarSettings =>
      isJapanese ? 'Command Bar 設定' : 'Command Bar settings';
  String get commandBarDescription => isJapanese
      ? '候補ソース、表示数、起動方法を調整します。'
      : 'Adjust result sources, density, and how the palette opens.';
  String get commandBarPreviewDescription => isJapanese
      ? 'Command Bar が集約するソースとショートカットを確認できます。'
      : 'Review the sources and shortcut that drive the command palette.';
  String get commandBarSources => isJapanese ? '候補ソース' : 'Result sources';
  String get commandBarSourcesDescription => isJapanese
      ? '検索対象に含める項目を切り替えます。'
      : 'Choose which content types appear in results.';
  String get commandBarDensity => isJapanese ? '表示件数' : 'Result density';
  String get commandBarDensityDescription => isJapanese
      ? '1 回の検索で表示する最大件数を選択します。'
      : 'Choose the maximum number of results shown per query.';
  String get commandBarOpenShortcut =>
      isJapanese ? '起動ショートカット' : 'Open shortcut';
  String get commandBarOpenShortcutDescription => isJapanese
      ? 'ショートカットの変更は下のショートカット設定から行えます。'
      : 'Change the key binding from the shortcut controls below.';
  String get commandBarSourceCommands => isJapanese ? 'コマンド' : 'Commands';
  String get commandBarSourceTabs => isJapanese ? 'タブ' : 'Tabs';
  String get commandBarSourceBookmarks => isJapanese ? 'ブックマーク' : 'Bookmarks';
  String get commandBarSourceHistory => isJapanese ? '履歴' : 'History';
  String get commandBarSourceActions =>
      isJapanese ? 'URL / 検索' : 'URL / Search';
  String get commandBarSourceCommandsDescription => isJapanese
      ? '新しいタブや設定などのアクションを表示します。'
      : 'Show built-in browser actions such as opening tabs or settings.';
  String get commandBarSourceTabsDescription => isJapanese
      ? '現在開いているタブを検索対象に含めます。'
      : 'Include currently open tabs in search results.';
  String get commandBarSourceBookmarksDescription => isJapanese
      ? '保存済みブックマークを候補に含めます。'
      : 'Include saved bookmarks in the result list.';
  String get commandBarSourceHistoryDescription => isJapanese
      ? '最近の履歴を候補に含めます。'
      : 'Include recent browsing history in results.';
  String get commandBarSourceActionsDescription => isJapanese
      ? '入力した URL を直接開く候補と Web 検索候補を表示します。'
      : 'Show direct URL-open and web-search actions for typed input.';
  String commandBarResultsCount(int count) =>
      isJapanese ? '$count 件を表示' : 'Show $count results';
  String get informationDescription => isJapanese
      ? 'アプリのバージョン、実行環境、現在の構成を確認します。'
      : 'Review the app version, runtime, and current configuration.';
  String get informationHeroTitle =>
      isJapanese ? 'Fubuki Browser 情報' : 'Fubuki Browser information';
  String get informationHeroBody => isJapanese
      ? '現在のビルドと実行環境を、設定とあわせて確認できます。'
      : 'See the active build, runtime, and current setup in one place.';
  String get buildNumberLabel => isJapanese ? 'ビルド番号' : 'Build number';
  String get runtimeDesktopAdapter => isJapanese
      ? 'Flutter / desktop WebView adapter'
      : 'Flutter / desktop WebView adapter';
  String get configuration => isJapanese ? '構成' : 'Configuration';
  String get currentPlatform => isJapanese ? 'プラットフォーム' : 'Platform';
  String get currentTheme => isJapanese ? '現在のテーマ' : 'Current theme';
  String get currentLocale => isJapanese ? '現在の言語' : 'Current language';
  String get currentTabLayout => isJapanese ? 'タブレイアウト' : 'Tab layout';
  String get currentCommandBar =>
      isJapanese ? 'Command Bar 構成' : 'Command Bar configuration';
  String get horizontalTabs => isJapanese ? '水平タブ' : 'Horizontal tabs';
  String get enabledSources => isJapanese ? '有効ソース' : 'Enabled sources';
  String get commandBarHint => isJapanese
      ? 'コマンド、タブ、履歴、ブックマークを検索'
      : 'Search commands, tabs, history, and bookmarks';
  String get commandBarEmpty =>
      isJapanese ? '一致する候補がありません。' : 'No matching results.';
  String get commandBarExecutionError =>
      isJapanese ? 'この操作は実行できませんでした。' : 'This action could not be completed.';
  String get commandBarOpenUrl => isJapanese ? 'この URL を開く' : 'Open this URL';
  String get commandBarSearchQuery =>
      isJapanese ? '現在の検索エンジンで検索' : 'Search with current engine';
  String get commandTypeCommand => isJapanese ? 'Command' : 'Command';
  String get commandTypeTab => isJapanese ? 'Tab' : 'Tab';
  String get commandTypeBookmark => isJapanese ? 'Bookmark' : 'Bookmark';
  String get commandTypeHistory => isJapanese ? 'History' : 'History';
  String get commandTypeUrl => isJapanese ? 'URL' : 'URL';
  String get commandTypeSearch => isJapanese ? 'Search' : 'Search';
  String get addBookmark => isJapanese ? 'ブックマークに追加' : 'Add bookmark';
  String get removeBookmark => isJapanese ? 'ブックマークを削除' : 'Remove bookmark';
  String get delete => isJapanese ? '削除' : 'Delete';
  String get searchTheWeb => isJapanese ? 'Web を検索' : 'Search the web';
  String get searchOrEnterAddress =>
      isJapanese ? '検索またはアドレスを入力' : 'Search or enter address';
  String get back => isJapanese ? '戻る' : 'Back';
  String get forward => isJapanese ? '進む' : 'Forward';
  String get reload => isJapanese ? '再読み込み' : 'Reload';
  String get menu => isJapanese ? 'メニュー' : 'Menu';
  String get pageLoadFailed =>
      isJapanese ? 'ページを開けませんでした' : 'The page could not be opened';
  String get tryAnotherAddress => isJapanese
      ? 'アドレスを確認して再読み込みしてください'
      : 'Check the address and try reloading.';
  String get goHome => isJapanese ? 'ホームへ戻る' : 'Go home';
  String get copyUrl => isJapanese ? 'URLをコピー' : 'Copy URL';
  String get urlCopied => isJapanese ? 'URLをコピーしました。' : 'URL copied.';
  String errorCode(int code) =>
      isJapanese ? 'エラーコード $code' : 'Error code $code';
  String get openNewTabAction => isJapanese ? '新しいタブを開く' : 'Open new tab';
  String get closeCurrentTabAction =>
      isJapanese ? '現在のタブを閉じる' : 'Close current tab';
  String get openCommandBarAction =>
      isJapanese ? 'Command Bar を開く' : 'Open command bar';
  String get openSettingsAction => isJapanese ? '設定を開く' : 'Open settings';
  String get openFubukiStartAction =>
      isJapanese ? 'Fubuki Start を開く' : 'Open Fubuki Start';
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
  String get searchBookmarks => isJapanese ? 'ブックマークを検索' : 'Search bookmarks';
  String get searchHistory => isJapanese ? '履歴を検索' : 'Search history';
  String get noBookmarks =>
      isJapanese ? 'ブックマークはまだありません。' : 'No bookmarks yet.';
  String get noHistory => isJapanese ? '履歴はまだありません。' : 'No history yet.';
  String get noSearchResults =>
      isJapanese ? '一致する項目はありません。' : 'No matching items.';
  String get edit => isJapanese ? '編集' : 'Edit';
  String get editBookmark => isJapanese ? 'ブックマークを編集' : 'Edit bookmark';
  String get bookmarkTitle => isJapanese ? 'ブックマーク名' : 'Bookmark title';
  String get deleteBookmarkQuestion =>
      isJapanese ? 'ブックマークを削除しますか？' : 'Delete bookmark?';
  String get deleteHistoryQuestion =>
      isJapanese ? '履歴項目を削除しますか？' : 'Delete history item?';
  String get recentHistory => isJapanese ? '最近開いた履歴' : 'Recently opened';
  String get emptyRecentHistory => isJapanese
      ? 'ページを開くと、ここに最近の履歴が表示されます。'
      : 'Recently opened pages will appear here.';
  String get emptyBookmarks => isJapanese
      ? 'ブックマークすると、ここからすぐ開けます。'
      : 'Saved bookmarks will appear here.';
  String get chooseSearchAndHomepage => isJapanese
      ? '検索の解決方法と新しいセッションの開始先を選択します。'
      : 'Choose how searches resolve and where a fresh session begins.';
  String get appearanceDescription => isJapanese
      ? 'テーマ、言語、フォント、タブ配置を調整します。'
      : 'Adjust theme, language, font, and tab layout.';
  String get generalDescription => isJapanese
      ? '見た目、言語、タブ表示など、毎日使う設定をまとめています。'
      : 'Collects the visual and day-to-day browser settings in one place.';
  String get shortcutsDescription => isJapanese
      ? '主要アクションのキー割り当てを変更できます。'
      : 'Customize key bindings for common browser actions.';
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
      ? '軽量で高速なオープンソースブラウザ'
      : 'Lightweight, fast, open-source browser';
  String get engine => isJapanese ? 'エンジン' : 'Engine';
  String get extensionPolicy => isJapanese ? '拡張機能ポリシー' : 'Extension policy';
  String get extensionDisabled => isJapanese
      ? 'Chrome 拡張機能のインストールは無効'
      : 'Chrome extension installation disabled';
  String get newTab => isJapanese ? '新しいタブ' : 'New tab';
  String get search => isJapanese ? '検索' : 'Search';
  String get newTabAndHome => isJapanese ? '新しいタブ / ホーム' : 'New tab / Home';
  String get tabs => isJapanese ? 'タブ' : 'Tabs';
  String get downloads => isJapanese ? 'ダウンロード' : 'Downloads';
  String get privacy => isJapanese ? 'プライバシー' : 'Privacy';
  String get developer => isJapanese ? '開発者向け' : 'Developer';
  String get searchSettings => isJapanese ? '設定を検索' : 'Search settings';
  String get resetSettings => isJapanese ? '設定をリセット' : 'Reset settings';
  String get resetSettingsQuestion =>
      isJapanese ? '設定をリセットしますか？' : 'Reset settings?';
  String get resetSettingsDescription => isJapanese
      ? '検索、外観、ホーム、タブ、ショートカット設定を既定値に戻します。'
      : 'Search, appearance, home, tabs, and shortcut settings will return to defaults.';
  String get settingsReset => isJapanese ? '設定をリセットしました。' : 'Settings reset.';
  String get appliedImmediately =>
      isJapanese ? '変更はすぐに反映されます。' : 'Changes apply immediately.';
  String get restartRequired =>
      isJapanese ? '再起動が必要な設定はありません。' : 'No setting here requires restart.';
  String get noSettingsResults =>
      isJapanese ? '一致する設定はありません。' : 'No matching settings.';
  String get downloadsDescription => isJapanese
      ? 'ダウンロード先と保存動作を確認します。'
      : 'Review download location and save behavior.';
  String get downloadLocation => isJapanese ? '保存先フォルダ' : 'Download folder';
  String get downloadLocationDescription => isJapanese
      ? 'ダウンロードを保存するフォルダを選択します。'
      : 'Choose the folder where downloads are saved.';
  String get downloadLocationDefault =>
      isJapanese ? 'システム標準のダウンロードフォルダ' : 'System default Downloads folder';
  String get chooseFolder => isJapanese ? 'フォルダを選択' : 'Choose folder';
  String get useDefault => isJapanese ? '標準に戻す' : 'Use default';
  String get downloadLocationUpdated =>
      isJapanese ? 'ダウンロード保存先を更新しました。' : 'Download folder updated.';
  String get revealInFinder => isJapanese ? '保存場所を開く' : 'Show in Finder';
  String get openDownloadFolder => isJapanese ? '保存場所を開く' : 'Open location';
  String get privacyDescription => isJapanese
      ? 'ローカルに保存された閲覧データを管理します。'
      : 'Manage browsing data stored on this device.';
  String get developerDescription => isJapanese
      ? '実行環境と開発者向け情報を確認します。'
      : 'Inspect runtime and developer-facing details.';
  String get tabsDescription => isJapanese
      ? 'タブの表示位置と移動方法を調整します。'
      : 'Adjust tab placement and navigation.';
  String get downloadLocationManaged => isJapanese
      ? '保存先を指定しない場合は、システム標準のダウンロードフォルダを使用します。'
      : 'If no custom folder is selected, the system Downloads folder is used.';
  String get downloadLocationUnsupported => isJapanese
      ? 'このエンジンでは保存先フォルダの変更に対応していません。'
      : 'This engine does not support changing the download folder.';
  String get downloadInProgress => isJapanese ? 'ダウンロード中' : 'Downloading';
  String get downloadCompleted => isJapanese ? 'ダウンロード完了' : 'Download complete';
  String get downloadFailed => isJapanese ? 'ダウンロード失敗' : 'Download failed';
  String get downloadCanceled => isJapanese ? 'ダウンロードを中止' : 'Download canceled';
  String get downloadPreparing =>
      isJapanese ? 'ダウンロードを開始しています…' : 'Starting download...';
  String get downloadUnknownFile =>
      isJapanese ? 'ファイル名を取得中' : 'Resolving file name';
  String get downloadProgressUnknown =>
      isJapanese ? 'サイズを取得中' : 'Waiting for file size';
  String get downloadOpenFolderFailed =>
      isJapanese ? '保存場所を開けませんでした。' : 'Could not open the saved location.';
  String get downloadOpenFolderUnsupported => isJapanese
      ? 'このエンジンでは保存場所を開けません。'
      : 'This engine cannot open the saved location.';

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
