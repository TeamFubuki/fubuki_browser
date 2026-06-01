# Contributing

## Development Principles

- Keep UI logic out of the engine layer.
- Keep native code limited to platform webview integration and runner concerns.
- Prefer Dart implementation for application behavior, persistence, and browser state.
- Preserve the `ui / core / engine / storage` split.

## Setup

1. Install Flutter with desktop support.
2. Generate runner files if needed:

```bash
flutter create . --platforms=windows,macos,linux
```

3. Fetch dependencies:

```bash
flutter pub get
```

## Pull Requests

- Keep changes scoped.
- Add or update tests where practical.
- Document any adapter or native bridge changes in `docs/architecture.md`.
