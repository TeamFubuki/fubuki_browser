import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../web_engine_adapter.dart';

class DesktopWebviewWindowAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};
  final Map<String, _DesktopWebviewSession> _sessions =
      <String, _DesktopWebviewSession>{};
  final Map<String, _DesktopTabState> _tabStates = <String, _DesktopTabState>{};

  @override
  Future<void> createTab(String tabId) async {
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
    _tabStates[tabId] = const _DesktopTabState(
      headline: 'Native webview window is ready.',
      detail: 'Open a URL to launch the tab in a platform webview window.',
    );

    try {
      _sessions[tabId] = await _createSession(tabId);
      _updateState(
        tabId,
        headline: 'Native webview window is ready.',
        detail: 'This tab will open in a separate platform webview window.',
      );
    } catch (error) {
      _updateState(
        tabId,
        headline: 'Webview runtime is unavailable.',
        detail: '$error\n\n${_runtimeHelpMessage()}',
        isError: true,
      );
    }
  }

  @override
  Future<void> closeTab(String tabId) async {
    final session = _sessions.remove(tabId);
    if (session != null) {
      await session.dispose();
    }
    _tabStates.remove(tabId);
    final controller = _controllers.remove(tabId);
    if (controller != null) {
      await controller.close();
    }
  }

  @override
  Future<void> loadUrl(String tabId, String url) async {
    final session = _sessions[tabId];
    if (session == null) {
      _updateState(
        tabId,
        headline: 'Webview window is not available.',
        detail: _runtimeHelpMessage(),
        isError: true,
      );
      return;
    }

    _updateState(
      tabId,
      headline: 'Loading in a native webview window.',
      detail: url,
      currentUrl: url,
    );
    _emit(
      tabId,
      PageMetadataChangedEvent(title: url, url: url),
    );
    _emit(
      tabId,
      const LoadStateChangedEvent(isLoading: true, progress: 0),
    );

    try {
      await session.load(url);
    } catch (error) {
      _updateState(
        tabId,
        headline: 'Failed to load the page.',
        detail: '$error',
        currentUrl: url,
        isError: true,
      );
      _emit(
        tabId,
        const LoadStateChangedEvent(isLoading: false, progress: 1),
      );
    }
  }

  @override
  Future<void> goBack(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.goBack();
    }
  }

  @override
  Future<void> goForward(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.goForward();
    }
  }

  @override
  Future<void> reload(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.reload();
    }
  }

  @override
  Future<void> stop(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.stop();
    }
  }

  @override
  Future<void> openDevTools(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.openDevTools();
    }
  }

  @override
  Future<void> chooseDownloadPath(String tabId) async {}

  @override
  Widget buildView(String tabId) {
    final state = _tabStates[tabId] ?? const _DesktopTabState();
    final borderColor =
        state.isError ? const Color(0xFFB91C1C) : const Color(0xFFCBD5E1);
    final accentColor =
        state.isError ? const Color(0xFFFEE2E2) : const Color(0xFFE0F2FE);

    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                border: Border.all(color: borderColor, width: 1.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        state.isError ? 'Runtime check' : 'Desktop webview',
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.headline,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.detail,
                      style: const TextStyle(
                        color: Color(0xFF475569),
                        height: 1.5,
                        fontSize: 15,
                      ),
                    ),
                    if (state.currentUrl.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SelectableText(
                        state.currentUrl,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Stream<WebEngineEvent> eventsFor(String tabId) {
    return _controllers
        .putIfAbsent(
          tabId,
          () => StreamController<WebEngineEvent>.broadcast(),
        )
        .stream;
  }

  @override
  void dispose() {
    for (final session in _sessions.values) {
      unawaited(session.dispose());
    }
    for (final controller in _controllers.values) {
      controller.close();
    }
    _sessions.clear();
    _controllers.clear();
    _tabStates.clear();
  }

  Future<_DesktopWebviewSession> _createSession(String tabId) async {
    if (Platform.isWindows) {
      final isAvailable = await WebviewWindow.isWebviewAvailable();
      if (!isAvailable) {
        throw StateError('WebView2 runtime is not installed.');
      }
    }

    final supportDirectory = await getApplicationSupportDirectory();
    final windowDataDirectory = p.join(
      supportDirectory.path,
      'native_webview',
      'windows_data',
    );

    final dynamic webview = await WebviewWindow.create(
      configuration: CreateConfiguration(
        title: 'Fubuki Browser',
        userDataFolderWindows: windowDataDirectory,
        windowWidth: 1280,
        windowHeight: 860,
      ),
    );

    return _DesktopWebviewSession(
      tabId: tabId,
      webview: webview,
      onUrlChanged: (url) {
        _updateState(
          tabId,
          headline: 'Opened in a native webview window.',
          detail: 'Navigation is handled by the platform webview window.',
          currentUrl: url,
        );
        _emit(tabId, PageMetadataChangedEvent(title: url, url: url));
      },
      onLoadStateChanged: (isLoading) {
        _emit(
          tabId,
          LoadStateChangedEvent(
            isLoading: isLoading,
            progress: isLoading ? null : 1,
          ),
        );
      },
      onClosed: () {
        _updateState(
          tabId,
          headline: 'Native webview window was closed.',
          detail: 'Load a URL again to reopen the tab window.',
        );
      },
    )..initialize();
  }

  void _emit(String tabId, WebEngineEvent event) {
    _controllers[tabId]?.add(event);
  }

  void _updateState(
    String tabId, {
    required String headline,
    required String detail,
    String? currentUrl,
    bool isError = false,
  }) {
    _tabStates[tabId] = _DesktopTabState(
      headline: headline,
      detail: detail,
      currentUrl: currentUrl ?? _tabStates[tabId]?.currentUrl ?? '',
      isError: isError,
    );
  }

  String _runtimeHelpMessage() {
    if (Platform.isWindows) {
      return 'Windows requires Microsoft WebView2 Runtime.';
    }
    if (Platform.isLinux) {
      return 'Linux requires WebKitGTK 4.1 (or 4.0) and libsoup 3 runtime packages.';
    }
    return 'macOS uses WKWebView and should work without extra browser runtimes.';
  }
}

class _DesktopWebviewSession {
  _DesktopWebviewSession({
    required this.tabId,
    required this.webview,
    required this.onUrlChanged,
    required this.onLoadStateChanged,
    required this.onClosed,
  });

  final String tabId;
  final dynamic webview;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<bool> onLoadStateChanged;
  final VoidCallback onClosed;

  ValueListenable<bool>? _isNavigatingListenable;
  VoidCallback? _isNavigatingListener;

  void initialize() {
    _attachUrlCallback();
    _attachLoadStateListener();
    _attachCloseHandler();
  }

  Future<void> load(String url) async {
    await Future<void>.sync(() {
      webview.launch(url);
    });
  }

  Future<void> goBack() async {
    await _invokeVoid('back');
  }

  Future<void> goForward() async {
    await _invokeVoid('forward');
  }

  Future<void> reload() async {
    await _invokeVoid('reload');
  }

  Future<void> stop() async {
    try {
      await _invokeVoid('stop');
    } catch (_) {}
  }

  Future<void> openDevTools() async {
    try {
      await _invokeVoid('openDevToolsWindow');
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_isNavigatingListenable != null && _isNavigatingListener != null) {
      _isNavigatingListenable!.removeListener(_isNavigatingListener!);
    }
    try {
      webview.close();
    } catch (_) {}
  }

  void _attachUrlCallback() {
    try {
      webview.addOnUrlRequestCallback((String url) {
        onUrlChanged(url);
      });
    } catch (_) {}
  }

  void _attachLoadStateListener() {
    try {
      final value = webview.isNavigating;
      if (value is ValueListenable<bool>) {
        _isNavigatingListenable = value;
        _isNavigatingListener = () {
          onLoadStateChanged(value.value);
        };
        value.addListener(_isNavigatingListener!);
      }
    } catch (_) {}
  }

  void _attachCloseHandler() {
    try {
      final closeFuture = webview.onClose;
      if (closeFuture is Future) {
        closeFuture.then((_) => onClosed());
      }
    } catch (_) {}
  }

  Future<void> _invokeVoid(String method) async {
    final dynamic target = webview;
    switch (method) {
      case 'back':
        await target.back();
        return;
      case 'forward':
        await target.forward();
        return;
      case 'reload':
        await target.reload();
        return;
      case 'stop':
        await target.stop();
        return;
      case 'openDevToolsWindow':
        await target.openDevToolsWindow();
        return;
    }
  }
}

class _DesktopTabState {
  const _DesktopTabState({
    this.headline = 'Desktop webview is idle.',
    this.detail = 'Load a URL to open a native browser window for this tab.',
    this.currentUrl = '',
    this.isError = false,
  });

  final String headline;
  final String detail;
  final String currentUrl;
  final bool isError;
}
