# Browser-game performance roadmap

## Goal

Improve frame-time stability and input responsiveness for WebGL, Canvas, and JavaScript-heavy browser games without enabling unsafe Chromium switches or regressing normal browsing.

This roadmap is intentionally split by runtime:

- **macOS / CEF:** native child views are embedded inside the Flutter surface.
- **Windows / Linux desktop_webview_window:** each tab is currently represented by a separate native webview window, so equivalent optimizations require runtime-specific APIs.

## Findings from the current implementation

1. `BrowserSurface` keeps previously created tab views in `_builtViews` and places every tab in the widget tree. Inactive tabs are wrapped in `Offstage`, but their view objects remain retained.
2. The macOS CEF bridge already supports re-attaching an existing CEF browser NSView to a new Flutter container (`AttachExistingBrowserView`). This makes an active-tab-only mounting strategy feasible without discarding the CEF browser session.
3. CEF request filtering evaluates configured adblock rules sequentially for each request. Asset-heavy games can generate many requests during startup and updates.
4. CEF is initialized with `LOGSEVERITY_INFO`; this should be reduced for release builds only after confirming that release diagnostics remain sufficient.

## Phase 0 — establish repeatable measurements

Before tuning, capture these values for the same game page and device:

- Median and 1% low frame rate / frame time during an identical 60-second scenario.
- Main-process CPU, renderer-process CPU, GPU, GPU memory, and total resident memory.
- Input-to-frame latency impression using the same repeated mouse/keyboard sequence.
- Tab switch time from a game tab to a normal page and back.
- Baseline with one game tab, then with one game tab plus 5 inactive tabs.

Record the browser runtime, OS version, display refresh rate, site URL, in-game graphics settings, and whether adblock is enabled. Never compare results from different game scenes.

## Phase 1 — active-tab-only native view mounting (highest priority)

### Why

`Offstage` hides inactive widgets but does not make them disappear from the element tree. For a native CEF platform view, that means the Flutter side can keep an inactive embedded view alive even though the user cannot see it.

### Design

- Keep the **CEF browser session** alive for each loaded tab.
- Mount only the active tab's Flutter platform view.
- When a tab becomes inactive, remove its `AppKitView` from `_LazyTabStack` rather than merely offstaging it.
- When it becomes active again, build a new `AppKitView` for that tab ID. The existing `AttachExistingBrowserView` path should re-parent the CEF NSView into the new container.
- Retain a small per-tab state record so that a tab that has never been visited is still lazily created only when first activated.

### Acceptance criteria

- A game tab keeps its page state after switching away and back.
- Only one CEF native child view is attached to the Flutter surface at a time.
- No black flash longer than one frame on tab return.
- Closing an inactive loaded tab releases its CEF browser normally.
- Keyboard focus returns to the active browser view after a tab switch.

### Regression tests

- Widget test: inactive `engineViewBuilder` output is not in the tree.
- Widget test: switching A → B → A calls the builder lazily and preserves tab metadata.
- macOS manual test: load a WebGL demo, switch tabs 20 times, then close both tabs.

## Phase 2 — native visibility hints for CEF

Add a small `setTabVisibility(tabId, visible)` hook to `WebEngineAdapter` with a default no-op implementation. The CEF adapter forwards it through the method channel.

On macOS, the native bridge should:

1. Call `browser->GetHost()->WasHidden(!visible)` for an existing browser.
2. Hide the native NSView while inactive and restore it before focusing the active tab.
3. Re-apply the browser view frame after restoring visibility.

The controller should call this hook whenever the active tab changes, when a tab is closed and replaced, and after initial-tab creation.

Do not treat `WasHidden` as a guarantee that page timers or network activity stop; validate it as a rendering/compositing optimization through measurements.

## Phase 3 — game-aware request filtering

Provide a per-tab temporary “Game focus” control:

- Suspend Fubuki’s own adblock-rule matching for that tab while enabled.
- Keep extension-install blocking and navigation safety checks active.
- Display a small active-state indicator so the user knows filtering is relaxed.
- Restore normal filtering when the tab is closed or the control is turned off.

This is safer than globally disabling adblock and targets the per-request rule scan that can matter on asset-heavy pages.

Longer term, replace the current linear rule traversal with pre-indexed host rules plus a separate wildcard list. Benchmark parsing time and per-request matching time before adopting a more complex matcher.

## Phase 4 — release logging and diagnostics

- Use warning-level CEF logging in release builds; retain info-level logging for debug builds.
- Add an opt-in diagnostics page that shows active runtime, active tab count, whether Game focus is enabled, and the current process-memory snapshot when available.
- Avoid placing a live per-frame performance overlay over the game surface in the first pass; overlays can distort the result they are meant to measure.

## Explicit non-goals

- Do not force `--ignore-gpu-blocklist`, `--disable-gpu-vsync`, or broad experimental Chromium flags by default.
- Do not disable browser sandboxing.
- Do not report a performance gain without a same-device, same-scene comparison.
- Do not optimize normal browsing by aggressively discarding background tabs; preserving tab state remains a product requirement.

## Suggested implementation order

1. Phase 0 benchmark sheet.
2. Phase 1 active-tab-only mounting.
3. Phase 2 CEF visibility hook.
4. Phase 3 per-tab Game focus and request-filter measurement.
5. Phase 4 release logging and diagnostics.
