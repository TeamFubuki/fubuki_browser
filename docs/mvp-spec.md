# Fubuki Browser MVP Specification

## Goals

Fubuki Browser is a desktop-only browser MVP for Windows, macOS, and Linux. The product uses Flutter/Dart for the application shell and UI, and a lightweight native webview adapter as the underlying engine layer.

## Functional Scope

### Included

- Single application window with multiple tabs
- Tab metadata: title, URL, load state, close action
- Address bar supporting direct URL input and search fallback
- Search engine setting with Google or DuckDuckGo default
- Navigation controls: back, forward, reload, stop
- Loading indicator / progress
- New tab page with simple logo and search box
- Bookmark storage: URL, title, created timestamp
- History storage: URL, title, accessed timestamp
- Settings storage: search engine, homepage, theme
- Themes: light, dark, system
- Minimal download workflow
- Optional DevTools hook

### Excluded

- Mobile
- Extensions
- Ad blocking
- Account system
- Data sync

## Architecture Constraints

- UI is implemented in Flutter.
- Business logic is implemented primarily in Dart.
- Native code is limited to platform webview integration and runner setup.
- UI must not directly depend on a concrete native webview widget or API.
- All browser commands and events go through `WebEngineAdapter`.

## Storage

- SQLite stores bookmarks and history.
- Settings are persisted in SQLite for consistency in the current scaffold.
- Search engine configuration resolves non-URL input into a search URL.

## MVP Acceptance Criteria

- App launches on a desktop target after Flutter runner generation and native setup.
- User can open multiple tabs and switch between them.
- Address bar accepts a URL and routes it to the active tab.
- Non-URL input resolves to the configured search engine URL.
- History records page visits.
- Bookmark creation persists in SQLite.
- Theme and homepage settings persist.

## Implementation Note

This repository includes the Dart-side MVP scaffold and persistence. The current implementation launches per-tab native webview windows through a shared adapter.
