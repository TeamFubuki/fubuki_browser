import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/models/app_settings.dart';
import '../web_engine_adapter.dart';

bool isAllowedDesktopWebviewNavigationUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) {
    return false;
  }

  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'http' || scheme == 'https') {
    return uri.host.isNotEmpty;
  }

  return scheme == 'about' && uri.path == 'blank';
}

class DesktopWebviewWindowAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};
  final Map<String, Webview> _sessions = <String, Webview>{};
  final Map<String, _WindowTabState> _tabStates = <String, _WindowTabState>{};
  final Map<String, VoidCallback> _navigationListeners =
      <String, VoidCallback>{};

  String? _windowsUserDataFolder;

  @override
  WebEngineCapabilities get capabilities => const WebEngineCapabilities();

  @override
  String get runtimeName => 'Flutter / desktop WebView adapter';

  @override
  Future<void> createTab(String tabId) async {
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
    _tabStates[tabId] = const _WindowTabState();

    await _checkRuntimeAvailability(tabId);
  }

  @override
  Future<void> closeTab(String tabId) async {
    _navigationListeners.remove(tabId)?.call();
    final session = _sessions.remove(tabId);
    session?.close();
    _tabStates.remove(tabId);
    final controller = _controllers.remove(tabId);
    await controller?.close();
  }

  @override
  Future<void> loadUrl(String tabId, String url) async {
    if (!isAllowedDesktopWebviewNavigationUrl(url)) {
      _blockNavigation(tabId, url);
      return;
    }

    final session = await _ensureSession(tabId);
    if (session == null) {
      return;
    }

    _updateState(
      tabId,
      headline: 'Launching webview window.',
      detail: url,
      currentUrl: url,
      isLoading: true,
      isError: false,
    );
    _emit(tabId, PageMetadataChangedEvent(title: url, url: url));
    _emit(tabId, const LoadStateChangedEvent(isLoading: true, progress: 0));
    _emit(
      tabId,
      NavigationStateChangedEvent(
        canGoBack: _tabStates[tabId]?.canGoBack,
        canGoForward: _tabStates[tabId]?.canGoForward,
        url: url,
        isLoading: true,
        progress: 0,
      ),
    );

    try {
      session.launch(url);
      unawaited(session.bringToForeground());
    } on PlatformException catch (error) {
      _updateState(
        tabId,
        headline: 'Failed to launch webview window.',
        detail: error.message ?? error.code,
        currentUrl: url,
        isError: true,
      );
      _emit(
        tabId,
        LoadErrorEvent(
          code: -1,
          errorText: error.message ?? error.code,
          failedUrl: url,
        ),
      );
      _emit(tabId, const LoadStateChangedEvent(isLoading: false, progress: 1));
      _emit(
        tabId,
        NavigationStateChangedEvent(
          canGoBack: null,
          canGoForward: null,
          url: url,
          isLoading: false,
          progress: 1,
        ),
      );
    }
  }

  @override
  Future<void> goBack(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.back();
    }
  }

  @override
  Future<void> goForward(String tabId) async {
    final session = _sessions[tabId];
    if (session != null) {
      await session.forward();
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
      await session.openDevToolsWindow();
    }
  }

  @override
  Future<String?> pickDownloadDirectory() async {
    throw UnsupportedError(
      'Desktop webview windows do not support choosing a download directory.',
    );
  }

  @override
  Future<void> revealDownloadInFolder(String path) async {
    throw UnsupportedError(
      'Desktop webview windows do not support revealing downloads in folder.',
    );
  }

  @override
  void updateSettings(AppSettings settings) {}

  @override
  Widget buildView(String tabId) {
    final state = _tabStates[tabId] ?? const _WindowTabState();
    final session = _sessions[tabId];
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
                        state.isError ? 'Runtime check' : 'WebView window',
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
                    if (!state.isError && session != null) ...[
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () {
                          unawaited(session.bringToForeground());
                        },
                        child: const Text('Bring webview window to front'),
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
    for (final listener in _navigationListeners.values) {
      listener();
    }
    for (final session in _sessions.values) {
      session.close();
    }
    for (final controller in _controllers.values) {
      unawaited(controller.close());
    }
    _navigationListeners.clear();
    _sessions.clear();
    _controllers.clear();
    _tabStates.clear();
  }

  Future<Webview?> _ensureSession(String tabId) async {
    final existing = _sessions[tabId];
    if (existing != null) {
      return existing;
    }

    final isAvailable = await _checkRuntimeAvailability(tabId);
    if (!isAvailable) {
      return null;
    }

    final configuration = await _createConfiguration();
    try {
      final webview = await WebviewWindow.create(
        configuration: configuration,
      );
      _sessions[tabId] = webview;
      _attachListeners(tabId, webview);
      _updateState(
        tabId,
        headline: 'Webview window ready.',
        detail: 'Open a URL to launch a native webview window.',
        isError: false,
      );
      return webview;
    } on PlatformException catch (error) {
      _updateState(
        tabId,
        headline: 'Failed to create webview window.',
        detail: error.message ?? error.code,
        isError: true,
      );
      _emit(
        tabId,
        LoadErrorEvent(
          code: -1,
          errorText: error.message ?? error.code,
        ),
      );
      _emit(tabId, const LoadStateChangedEvent(isLoading: false, progress: 1));
      return null;
    }
  }

  void _blockNavigation(String tabId, String url) {
    _updateState(
      tabId,
      headline: 'Blocked unsafe navigation.',
      detail: 'Fubuki only allows http and https pages in this webview.',
      currentUrl: _tabStates[tabId]?.currentUrl ?? '',
      isLoading: false,
      isError: true,
    );
    _emit(
      tabId,
      LoadErrorEvent(
        code: -1,
        errorText: 'Blocked unsafe navigation scheme.',
        failedUrl: url,
      ),
    );
    _emit(tabId, const LoadStateChangedEvent(isLoading: false, progress: 1));
  }

  void _attachListeners(String tabId, Webview webview) {
    webview.setOnHistoryChangedCallback((canGoBack, canGoForward) {
      final state = _tabStates[tabId];
      _updateState(
        tabId,
        headline: state?.headline ?? 'Page loaded.',
        detail: state?.detail ?? '',
        currentUrl: state?.currentUrl,
        isLoading: state?.isLoading ?? false,
        isError: state?.isError ?? false,
        canGoBack: canGoBack,
        canGoForward: canGoForward,
      );
      _emit(
        tabId,
        NavigationStateChangedEvent(
          canGoBack: canGoBack,
          canGoForward: canGoForward,
          url: state?.currentUrl,
          isLoading: state?.isLoading,
        ),
      );
    });

    webview.setOnUrlRequestCallback((url) {
      if (!isAllowedDesktopWebviewNavigationUrl(url)) {
        _blockNavigation(tabId, url);
        return false;
      }

      _updateState(
        tabId,
        headline: 'Loading page.',
        detail: url,
        currentUrl: url,
        isLoading: true,
        isError: false,
      );
      _emit(tabId, PageMetadataChangedEvent(title: url, url: url));
      _emit(tabId, const LoadStateChangedEvent(isLoading: true));
      _emit(
        tabId,
        NavigationStateChangedEvent(
          canGoBack: _tabStates[tabId]?.canGoBack,
          canGoForward: _tabStates[tabId]?.canGoForward,
          url: url,
          isLoading: true,
        ),
      );
      return true;
    });

    void navigationListener() {
      final isLoading = webview.isNavigating.value;
      _updateState(
        tabId,
        headline: isLoading ? 'Loading page.' : 'Page loaded.',
        detail: _tabStates[tabId]?.currentUrl ?? '',
        isLoading: isLoading,
        isError: false,
      );
      _emit(
        tabId,
        LoadStateChangedEvent(
          isLoading: isLoading,
          progress: isLoading ? null : 1,
        ),
      );
      _emit(
        tabId,
        NavigationStateChangedEvent(
          canGoBack: _tabStates[tabId]?.canGoBack,
          canGoForward: _tabStates[tabId]?.canGoForward,
          isLoading: isLoading,
          progress: isLoading ? null : 1,
        ),
      );
    }

    webview.isNavigating.addListener(navigationListener);
    _navigationListeners[tabId] = () {
      webview.isNavigating.removeListener(navigationListener);
    };

    unawaited(
      webview.onClose.then((_) {
        _handleWebviewClosed(tabId);
      }),
    );
  }

  void _handleWebviewClosed(String tabId) {
    _navigationListeners.remove(tabId)?.call();
    _sessions.remove(tabId);
    _updateState(
      tabId,
      headline: 'Webview window closed.',
      detail: 'Open a URL to launch a new window.',
      isLoading: false,
      isError: false,
    );
    _emit(tabId, const LoadStateChangedEvent(isLoading: false, progress: 1));
    _emit(
      tabId,
      const NavigationStateChangedEvent(
        canGoBack: null,
        canGoForward: null,
        isLoading: false,
        progress: 1,
      ),
    );
  }

  Future<CreateConfiguration> _createConfiguration() async {
    final titleBarTopPadding = Platform.isMacOS ? 24 : 0;
    final userDataFolderWindows = await _resolveWindowsUserDataFolder();
    return CreateConfiguration(
      title: 'Fubuki Browser',
      titleBarTopPadding: titleBarTopPadding,
      userDataFolderWindows:
          userDataFolderWindows ?? CreateConfiguration().userDataFolderWindows,
    );
  }

  Future<bool> _checkRuntimeAvailability(String tabId) async {
    try {
      final isAvailable = await WebviewWindow.isWebviewAvailable();
      if (!isAvailable) {
        final errorText = Platform.isWindows
            ? 'WebView2 runtime is missing.'
            : 'WebView runtime is unavailable.';
        _updateState(
          tabId,
          headline: Platform.isWindows
              ? 'WebView2 runtime is missing.'
              : 'WebView runtime is unavailable.',
          detail: _runtimeHelpMessage(),
          isError: true,
        );
        _emit(
          tabId,
          LoadErrorEvent(
            code: -1,
            errorText: errorText,
          ),
        );
        _emit(
          tabId,
          const LoadStateChangedEvent(isLoading: false, progress: 1),
        );
        _emit(
          tabId,
          const NavigationStateChangedEvent(
            canGoBack: null,
            canGoForward: null,
            isLoading: false,
            progress: 1,
          ),
        );
      }
      return isAvailable;
    } on PlatformException catch (error) {
      _updateState(
        tabId,
        headline: 'WebView runtime check failed.',
        detail: error.message ?? error.code,
        isError: true,
      );
      _emit(
        tabId,
        LoadErrorEvent(
          code: -1,
          errorText: error.message ?? error.code,
        ),
      );
      _emit(tabId, const LoadStateChangedEvent(isLoading: false, progress: 1));
      _emit(
        tabId,
        const NavigationStateChangedEvent(
          canGoBack: null,
          canGoForward: null,
          isLoading: false,
          progress: 1,
        ),
      );
      return false;
    }
  }

  Future<String?> _resolveWindowsUserDataFolder() async {
    if (!Platform.isWindows) {
      return null;
    }
    if (_windowsUserDataFolder != null) {
      return _windowsUserDataFolder;
    }
    final directory = await getApplicationSupportDirectory();
    _windowsUserDataFolder = p.join(directory.path, 'webview2');
    return _windowsUserDataFolder;
  }

  void _emit(String tabId, WebEngineEvent event) {
    _controllers[tabId]?.add(event);
  }

  void _updateState(
    String tabId, {
    required String headline,
    required String detail,
    String? currentUrl,
    bool isLoading = false,
    bool isError = false,
    bool? canGoBack,
    bool? canGoForward,
  }) {
    _tabStates[tabId] = _WindowTabState(
      headline: headline,
      detail: detail,
      currentUrl: currentUrl ?? _tabStates[tabId]?.currentUrl ?? '',
      isLoading: isLoading,
      isError: isError,
      canGoBack: canGoBack ?? _tabStates[tabId]?.canGoBack,
      canGoForward: canGoForward ?? _tabStates[tabId]?.canGoForward,
    );
  }

  String _runtimeHelpMessage() {
    if (Platform.isWindows) {
      return 'Install the WebView2 Runtime to enable the webview window.';
    }
    if (Platform.isLinux) {
      return 'Install WebKitGTK (libwebkit2gtk) and libsoup runtime packages.';
    }
    if (Platform.isMacOS) {
      return 'WKWebView should be available on macOS.';
    }
    return 'This build only supports desktop webview windows.';
  }
}

class _WindowTabState {
  const _WindowTabState({
    this.headline = 'Webview window ready.',
    this.detail = 'Open a URL to launch a native webview window.',
    this.currentUrl = '',
    this.isLoading = false,
    this.isError = false,
    this.canGoBack,
    this.canGoForward,
  });

  final String headline;
  final String detail;
  final String currentUrl;
  final bool isLoading;
  final bool isError;
  final bool? canGoBack;
  final bool? canGoForward;
}
