# Fubuki Browser

Fubuki Browser is a desktop-first browser MVP built with Flutter/Dart and designed around a lightweight desktop webview adapter.

## Status

This repository currently contains:

- A concrete MVP specification
- A Flutter desktop application skeleton
- Browser state, tabs, bookmarks, history, settings, and storage layers
- A `WebEngineAdapter` abstraction with macOS CEF support and a desktop webview window adapter for Windows/Linux

The current engine implementation uses CEF on macOS and `desktop_webview_window` on Windows/Linux, which opens each tab in a native platform webview window.

## MVP Scope

- Desktop only: Windows, macOS, Linux
- Multi-tab browser window
- Address bar with URL-or-search resolution
- Back, forward, reload, stop
- New tab page with logo and search box
- Bookmark persistence
- History persistence
- Settings persistence
- Light, dark, and system theme
- Minimal download and DevTools hooks reserved in the adapter

Out of scope for MVP:

- Mobile
- Extensions
- Sync
- Accounts
- Ad blocking

## Architecture

The codebase is split into four top-level layers under `lib/src/`:

- `ui`: Flutter widgets, theme, and view composition
- `core`: Browser models, controllers, use cases, and configuration
- `engine`: Web engine abstraction and desktop webview adapter
- `storage`: SQLite repositories and local persistence

The UI does not directly embed a browser implementation. All engine interaction goes through `WebEngineAdapter`.

## Quick Start

1. Install Flutter with desktop targets enabled.
2. Run `flutter create . --platforms=windows,macos,linux` if you want Flutter's generated desktop runner files in this repository.
3. Install dependencies:

```bash
flutter pub get
```

5. Run the desktop app:

```bash
flutter run -d macos
flutter run -d windows
flutter run -d linux
```

## Startup Test

Use the following sequence to confirm the project still boots cleanly after changes:

1. Refresh dependencies.

```bash
flutter pub get
```

2. Run static checks and tests.

```bash
flutter analyze
flutter test
```

3. Launch the desktop shell on your target platform.

```bash
flutter run -d macos
```

Successful startup for the current scaffold means:

- The app window opens without a Dart exception.
- The top toolbar and `Settings` section render.
- Loading a URL opens a native webview surface (CEF on macOS, WebView2/WebKit via `desktop_webview_window` elsewhere).

## Desktop Runtime Notes

- Windows uses WebView2 and may require the WebView2 Runtime on Windows 10.
- Linux requires WebKitGTK and libsoup runtime packages.
- macOS uses WKWebView.

## Key Files

- [docs/mvp-spec.md](/Users/yuki319jp/develop/fubuki_browser/docs/mvp-spec.md)
- [docs/architecture.md](/Users/yuki319jp/develop/fubuki_browser/docs/architecture.md)
- [lib/main.dart](/Users/yuki319jp/develop/fubuki_browser/lib/main.dart)
- [lib/src/core/browser_controller.dart](/Users/yuki319jp/develop/fubuki_browser/lib/src/core/browser_controller.dart)
- [lib/src/engine/web_engine_adapter.dart](/Users/yuki319jp/develop/fubuki_browser/lib/src/engine/web_engine_adapter.dart)

## OSS Notes

- License: MIT
- Contributions: PRs and issues are welcome
- Before publishing, replace placeholder branding, screenshots, and runtime setup details with concrete implementation docs
