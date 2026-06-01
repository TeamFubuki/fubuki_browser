# Architecture

## Layers

### `ui`

- App shell
- Window layout
- Tab strip
- Toolbar
- New tab page
- Bookmark/history/settings surfaces

### `core`

- Models
- Browser controller
- URL/search resolution
- Theme and settings logic

### `engine`

- `WebEngineAdapter` interface
- Per-tab session contracts
- Desktop webview window adapter

### `storage`

- SQLite database bootstrap
- Bookmark repository
- History repository
- Settings repository

## Adapter Boundary

`BrowserController` owns application state and drives engine instances by ID. The engine adapter is responsible for:

- Creating and destroying engine-backed tabs
- Loading URLs
- Reporting title, URL, loading state, and progress
- Exposing minimal download and DevTools hooks

The UI only binds to controller state. It never talks to platform channels directly.

## Native Responsibilities

- Native webview window creation per tab
- Platform runtime availability checks
- Browser navigation callbacks
- Optional download and DevTools hooks

## Planned Dart Responsibilities

- Tab lifecycle
- Address parsing and search fallback
- Bookmark/history/settings persistence
- Theme and layout
- Toolbar and tab UI behavior
