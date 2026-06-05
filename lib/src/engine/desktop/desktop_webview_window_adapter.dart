import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../core/models/app_settings.dart';
import '../web_engine_adapter.dart';

class DesktopWebviewWindowAdapter implements WebEngineAdapter {
  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};
  final Map<String, _DesktopWebviewSession> _sessions =
      <String, _DesktopWebviewSession>{};
  final Map<String, _DesktopTabState> _tabStates = <String, _DesktopTabState>{};
  AppSettings _settings = AppSettings.defaults();

  @override
  Future<void> createTab(String tabId) async {
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
    _tabStates[tabId] = const _DesktopTabState();

    try {
      _sessions[tabId] = await _createSession(tabId);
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
      headline: 'Loading page.',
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
  void updateSettings(AppSettings settings) {
    _settings = settings;
    for (final session in _sessions.values) {
      session.updateSettings(settings);
    }
  }

  @override
  Widget buildView(String tabId) {
    final session = _sessions[tabId];
    if (session != null) {
      return session.buildView();
    }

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
                        state.isError ? 'Runtime check' : 'WebView unavailable',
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
    if (!Platform.isMacOS) {
      throw StateError('Inline webview is currently enabled for macOS only.');
    }

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final webview = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white);

    return _DesktopWebviewSession(
      tabId: tabId,
      webview: webview,
      onUrlChanged: (url) {
        _updateState(
          tabId,
          headline: 'Page loaded.',
          detail: url,
          currentUrl: url,
        );
        _emit(tabId, PageMetadataChangedEvent(title: url, url: url));
      },
      onTitleChanged: (title) {
        _emit(tabId, PageMetadataChangedEvent(title: title));
      },
      onFaviconChanged: (faviconUrl) {
        _emit(tabId, PageMetadataChangedEvent(faviconUrl: faviconUrl));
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
      settings: _settings,
      onError: (message) {
        _updateState(
          tabId,
          headline: 'Failed to load the page.',
          detail: message,
          isError: true,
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
    if (Platform.isMacOS) {
      return 'macOS uses WKWebView and should work inside the main app window.';
    }
    return 'This build currently enables the inline webview implementation on macOS only.';
  }
}

class _DesktopWebviewSession {
  _DesktopWebviewSession({
    required this.tabId,
    required this.webview,
    required AppSettings settings,
    required this.onUrlChanged,
    required this.onTitleChanged,
    required this.onFaviconChanged,
    required this.onLoadStateChanged,
    required this.onError,
  }) : _settings = settings;

  final String tabId;
  final WebViewController webview;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onFaviconChanged;
  final ValueChanged<bool> onLoadStateChanged;
  final ValueChanged<String> onError;
  AppSettings _settings;

  static const List<String> _blockedHostFragments = [
    'doubleclick.net',
    'googlesyndication.com',
    'googleadservices.com',
    'adnxs.com',
    'taboola.com',
    'outbrain.com',
  ];

  static const String _adblockScript = r'''
(() => {
  const selectors = [
    '[id*="ad-"]',
    '[id^="ad_"]',
    '[class*=" ad-"]',
    '[class^="ad-"]',
    '[class*="ads"]',
    '[class*="sponsored"]',
    'iframe[src*="doubleclick"]',
    'iframe[src*="googlesyndication"]',
    '[aria-label*="advertisement" i]',
    '[data-testid*="ad"]'
  ];
  const hideAds = () => {
    for (const selector of selectors) {
      for (const node of document.querySelectorAll(selector)) {
        if (node instanceof HTMLElement) {
          node.style.setProperty('display', 'none', 'important');
          node.style.setProperty('visibility', 'hidden', 'important');
          node.style.setProperty('pointer-events', 'none', 'important');
        }
      }
    }
  };
  hideAds();
  const observer = new MutationObserver(() => hideAds());
  observer.observe(document.documentElement || document.body, {
    childList: true,
    subtree: true,
  });
})();
''';

  void initialize() {
    webview.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          if (!_settings.adblockEnabled) {
            return NavigationDecision.navigate;
          }
          if (_shouldBlockNavigation(request.url)) {
            onError('Blocked by Simple Adblock (Early Access): ${request.url}');
            onLoadStateChanged(false);
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
        onProgress: (progress) {
          onLoadStateChanged(progress < 100);
        },
        onPageStarted: (url) {
          onUrlChanged(url);
          onLoadStateChanged(true);
        },
        onPageFinished: (url) async {
          onUrlChanged(url);
          onLoadStateChanged(false);
          await _runAdblockIfNeeded();
          final title = await webview.getTitle();
          if (title != null && title.trim().isNotEmpty) {
            onTitleChanged(title.trim());
          }
          final faviconUrl = await _resolveFaviconUrl(url);
          onFaviconChanged(faviconUrl);
        },
        onUrlChange: (change) {
          final url = change.url;
          if (url != null && url.isNotEmpty) {
            onUrlChanged(url);
          }
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame ?? true) {
            onError(error.description);
            onLoadStateChanged(false);
          }
        },
      ),
    );

    final platformController = webview.platform;
    if (platformController is WebKitWebViewController) {
      platformController.setAllowsBackForwardNavigationGestures(true);
    }
  }

  void updateSettings(AppSettings settings) {
    _settings = settings;
  }

  Future<void> load(String url) async {
    await webview.loadRequest(Uri.parse(url));
  }

  Future<void> goBack() async {
    if (await webview.canGoBack()) {
      await webview.goBack();
    }
  }

  Future<void> goForward() async {
    if (await webview.canGoForward()) {
      await webview.goForward();
    }
  }

  Future<void> reload() async {
    await webview.reload();
  }

  Future<void> stop() async {
    await webview.runJavaScript('window.stop();');
  }

  Future<void> openDevTools() async {
    return;
  }

  Future<void> dispose() async {
    return;
  }

  bool _shouldBlockNavigation(String url) {
    final uri = Uri.tryParse(url);
    final host = uri?.host.toLowerCase() ?? '';
    if (host.isEmpty) {
      return false;
    }
    return _blockedHostFragments.any(host.contains);
  }

  Future<void> _runAdblockIfNeeded() async {
    if (!_settings.adblockEnabled) {
      return;
    }
    try {
      await webview.runJavaScript(_adblockScript);
    } catch (_) {
      // Early Access: failing ad cleanup should not break page loading.
    }
  }

  Future<String> _resolveFaviconUrl(String pageUrl) async {
    try {
      final result = await webview.runJavaScriptReturningResult(r'''
(() => {
  const links = Array.from(document.querySelectorAll('link[rel]'));
  const icon = links.find((link) => {
    const rel = (link.rel || '').toLowerCase();
    return rel.includes('icon');
  });
  if (icon && icon.href) {
    return icon.href;
  }
  return new URL('/favicon.ico', window.location.href).href;
})()
''');
      final normalized = _normalizeJavaScriptStringResult(result);
      if (normalized.isNotEmpty) {
        return normalized;
      }
    } catch (_) {
      // Fall through to the URL-based fallback below.
    }

    try {
      return Uri.parse(pageUrl).resolve('/favicon.ico').toString();
    } catch (_) {
      return '';
    }
  }

  String _normalizeJavaScriptStringResult(Object result) {
    if (result is String) {
      if (result == 'null' || result == 'undefined') {
        return '';
      }
      if (result.length >= 2 &&
          result.startsWith('"') &&
          result.endsWith('"')) {
        try {
          return jsonDecode(result) as String;
        } catch (_) {
          return result.substring(1, result.length - 1);
        }
      }
      return result;
    }
    return result.toString();
  }

  Widget buildView() {
    return ColoredBox(
      color: Colors.white,
      child: WebViewWidget(controller: webview),
    );
  }
}

class _DesktopTabState {
  const _DesktopTabState({
    this.headline = 'WebView is idle.',
    this.detail = 'Open a URL to load a page in this tab.',
    this.currentUrl = '',
    this.isError = false,
  });

  final String headline;
  final String detail;
  final String currentUrl;
  final bool isError;
}
