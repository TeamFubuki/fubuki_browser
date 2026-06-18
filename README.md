# Fubuki Browser

Fubuki Browser は、Flutter/Dart で作られているデスクトップ向けブラウザです。  
軽い UI と、差し替えしやすいブラウザエンジン境界を持つ構成で、タブ・履歴・ブックマーク・設定の基本機能をひと通り備えています。

## いまの状態

このリポジトリは、初期スケルトンではなく、次の機能を含む動作中の MVP 実装です。

- デスクトップ対応: macOS / Windows / Linux
- 複数タブ
- アドレスバー入力
- URL と検索語句の自動判定
- 戻る / 進む / 再読み込み / 停止
- 新規タブ用の `Fubuki Start` 画面
- ブックマーク保存
- 履歴保存
- 設定保存
- テーマ切り替え
- 日本語 / 英語の UI 切り替え
- 垂直タブ表示
- ショートカットキーのカスタマイズ

## プラットフォームごとの挙動

現在のブラウザエンジン実装は OS によって異なります。

- `macOS`: CEF ベースのビューをアプリ内に表示します
- `Windows / Linux`: `desktop_webview_window` を使い、各タブをネイティブ WebView ウィンドウとして開きます

そのため、見た目は共通でも、Web コンテンツの表示方式は完全には同一ではありません。

### Windows / Linux の WebView 制限

- Web コンテンツは Flutter ウィンドウ内ではなく、タブごとに別ネイティブウィンドウで開きます
- 利用する実体ランタイムは OS 依存です。`Windows` は WebView2、`Linux` は WebKitGTK 系ランタイムが必要です
- 現在の `desktop_webview_window` ベース実装では、ダウンロード保存先の選択や保存後ファイルの表示には対応していません

## 主な機能

### ブラウジング

- 入力内容が URL ならそのまま移動
- URL でない場合は、選択中の検索エンジンで検索
- 検索エンジンは `Google / DuckDuckGo / Bing / Brave Search` から選択可能

### 新規タブ

- `Fubuki Start` を開くモード
- 任意の Web ページを開くモード
- ホームページは検索エンジン連動またはカスタム URL を設定可能

### 外観

- `System / Light / Gray / Dark`
- `日本語 / English`
- UI フォント切り替え
- 垂直タブの ON / OFF

### 保存データ

- ブックマーク
- 閲覧履歴
- アプリ設定

保存には SQLite を利用しています。

## ディレクトリ構成

`lib/src/` は大きく 4 層に分かれています。

- `ui`: 画面、ウィジェット、テーマ、ローカライズ
- `core`: タブ状態、コントローラ、設定モデル、検索解決
- `engine`: `WebEngineAdapter` と各 OS 向け実装
- `storage`: SQLite データベースと各リポジトリ

UI からネイティブ実装を直接触らず、すべて `WebEngineAdapter` 経由で扱う構成です。

## セットアップ

### 1. Flutter を用意する

Flutter の desktop support を有効にしてください。

```bash
flutter doctor
flutter config --enable-macos-desktop --enable-windows-desktop --enable-linux-desktop
```

### 2. 依存関係を取得する

```bash
flutter pub get
```

### 3. アプリを起動する

```bash
flutter run -d macos
flutter run -d windows
flutter run -d linux
```

## 開発時の確認

変更後は最低限、次を通しておくと安全です。

```bash
flutter analyze
flutter test
```

## 実行時の補足

- `macOS` は CEF 連携コードを含みます。環境によっては、Flutter だけでなく CEF 側のネイティブ準備が必要です
- `Windows` は WebView2 Runtime が必要になる場合があります
- `Linux` は WebKitGTK などのランタイムが必要になる場合があります

## 現在の制限事項

- CEF ベースのアプリ内表示は現状 `macOS` のみです
- `Windows / Linux` は統合埋め込み表示ではなく、外部ネイティブ WebView ウィンドウ方式です
- `Windows / Linux` では一部のダウンロード関連操作に未対応です

## 主要ファイル

- [docs/mvp-spec.md](docs/mvp-spec.md)
- [docs/architecture.md](docs/architecture.md)
- [lib/main.dart](lib/main.dart)
- [lib/src/core/browser_controller.dart](lib/src/core/browser_controller.dart)
- [lib/src/engine/web_engine_adapter.dart](lib/src/engine/web_engine_adapter.dart)

## ライセンス

MIT License
