import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/browser_download.dart';
import '../../core/models/app_settings.dart';
import '../web_engine_adapter.dart';

class CefWebEngineAdapter implements WebEngineAdapter {
  CefWebEngineAdapter() {
    if (Platform.isMacOS) {
      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
            _handleNativeEvent,
            onError: _handleNativeError,
          );
    }
  }

  static const MethodChannel _methodChannel =
      MethodChannel('fubuki_browser/cef/commands');
  static const EventChannel _eventChannel =
      EventChannel('fubuki_browser/cef/events');
  static const String _viewType = 'fubuki_browser/cef_view';

  final Map<String, StreamController<WebEngineEvent>> _controllers =
      <String, StreamController<WebEngineEvent>>{};
  final Map<String, _EngineViewState> _viewStates =
      <String, _EngineViewState>{};

  StreamSubscription<dynamic>? _eventSubscription;

  @override
  WebEngineCapabilities get capabilities => const WebEngineCapabilities(
        supportsCustomDownloadDirectory: true,
        supportsRevealDownloadInFolder: true,
        supportsDownloadEvents: true,
      );

  @override
  String get runtimeName => 'Flutter / CEF (Chromium Embedded Framework)';

  @override
  Future<void> createTab(String tabId) async {
    debugPrint('[CefWebEngineAdapter] createTab tab=$tabId');
    _controllers.putIfAbsent(
      tabId,
      () => StreamController<WebEngineEvent>.broadcast(),
    );
    _viewStates[tabId] = const _EngineViewState();

    if (!Platform.isMacOS) {
      _viewStates[tabId] = const _EngineViewState(
        headline: 'CEF is only wired for macOS.',
        detail: 'This build currently exposes the CEF-backed engine on macOS.',
        isError: true,
      );
      return;
    }

    await _invoke('createTab', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<void> closeTab(String tabId) async {
    debugPrint('[CefWebEngineAdapter] closeTab requested tab=$tabId');
    if (Platform.isMacOS) {
      await _invoke('closeTab', <String, Object?>{'tabId': tabId});
    }

    _viewStates.remove(tabId);
    final controller = _controllers.remove(tabId);
    await controller?.close();
    debugPrint('[CefWebEngineAdapter] closeTab completed tab=$tabId');
  }

  @override
  Future<void> loadUrl(String tabId, String url) async {
    _viewStates[tabId] = _viewStates[tabId]?.copyWith(
          headline: 'Loading page.',
          detail: url,
          isError: false,
        ) ??
        _EngineViewState(
          headline: 'Loading page.',
          detail: url,
        );

    await _invoke('loadUrl', <String, Object?>{'tabId': tabId, 'url': url});
  }

  @override
  Future<void> goBack(String tabId) {
    return _invoke('goBack', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<void> goForward(String tabId) {
    return _invoke('goForward', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<void> reload(String tabId) {
    return _invoke('reload', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<void> stop(String tabId) {
    return _invoke('stop', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<void> openDevTools(String tabId) {
    return _invoke('openDevTools', <String, Object?>{'tabId': tabId});
  }

  @override
  Future<String?> pickDownloadDirectory() async {
    if (!Platform.isMacOS) {
      return null;
    }
    return _methodChannel.invokeMethod<String>('pickDownloadDirectory');
  }

  @override
  Future<void> revealDownloadInFolder(String path) {
    return _invoke(
      'revealDownloadInFolder',
      <String, Object?>{'path': path},
    );
  }

  @override
  void updateSettings(AppSettings settings) {
    if (!Platform.isMacOS) {
      return;
    }
    unawaited(
      _methodChannel.invokeMethod<void>('updateSettings', <String, Object?>{
        'downloadDirectoryPath': settings.downloadDirectoryPath,
        'webRequestLanguage': settings.webRequestLanguage.name,
      }),
    );
  }

  @override
  Widget buildView(String tabId) {
    if (!Platform.isMacOS) {
      return _buildPlaceholder(_viewStates[tabId] ?? const _EngineViewState());
    }

    final state = _viewStates[tabId];
    if (state != null && state.isError) {
      return _buildPlaceholder(state);
    }

    return AppKitView(
      viewType: _viewType,
      creationParams: <String, Object?>{'tabId': tabId},
      creationParamsCodec: const StandardMessageCodec(),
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
    unawaited(_eventSubscription?.cancel());
    for (final controller in _controllers.values) {
      unawaited(controller.close());
    }
    _controllers.clear();
    _viewStates.clear();
  }

  Future<void> _invoke(String method, Map<String, Object?> arguments) async {
    if (!Platform.isMacOS) {
      return;
    }

    try {
      await _methodChannel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (error) {
      final tabId = arguments['tabId'] as String?;
      if (tabId != null) {
        _viewStates[tabId] = _EngineViewState(
          headline: 'CEF command failed.',
          detail: error.message ?? error.code,
          isError: true,
        );
      }
      rethrow;
    }
  }

  void _handleNativeEvent(dynamic rawEvent) {
    if (rawEvent is! Map) {
      return;
    }

    final event = Map<Object?, Object?>.from(rawEvent);
    final tabId = event['tabId'] as String?;
    final type = event['type'] as String?;
    if (tabId == null || type == null) {
      return;
    }
    debugPrint('[CefWebEngineAdapter] nativeEvent type=$type tab=$tabId');

    switch (type) {
      case 'pageMetadataChanged':
        _controllers[tabId]?.add(
          PageMetadataChangedEvent(
            title: event['title'] as String?,
            url: event['url'] as String?,
            faviconUrl: event['faviconUrl'] as String?,
          ),
        );
      case 'loadStateChanged':
        _controllers[tabId]?.add(
          LoadStateChangedEvent(
            isLoading: event['isLoading'] as bool? ?? false,
            progress: (event['progress'] as num?)?.toDouble(),
          ),
        );
      case 'navigationStateChanged':
        _controllers[tabId]?.add(
          NavigationStateChangedEvent(
            canGoBack: event['canGoBack'] as bool?,
            canGoForward: event['canGoForward'] as bool?,
            url: event['url'] as String?,
            isLoading: event['isLoading'] as bool?,
            progress: (event['progress'] as num?)?.toDouble(),
          ),
        );
      case 'loadError':
        _viewStates[tabId] = _EngineViewState(
          headline: 'Failed to load the page.',
          detail: event['errorText'] as String? ?? 'Unknown CEF error.',
          isError: true,
        );
        _controllers[tabId]?.add(
          LoadErrorEvent(
            code: event['code'] as int? ?? -1,
            errorText: event['errorText'] as String? ?? 'Unknown CEF error.',
            failedUrl: event['failedUrl'] as String?,
          ),
        );
      case 'popupRequested':
        _controllers[tabId]?.add(
          PopupRequestedEvent(
            targetUrl: event['targetUrl'] as String? ?? '',
            frameName: event['frameName'] as String?,
          ),
        );
      case 'downloadStateChanged':
        _controllers[tabId]?.add(
          DownloadStateChangedEvent(
            downloadId: (event['downloadId'] as num?)?.toInt() ?? -1,
            status: _parseDownloadStatus(event['status'] as String?),
            fileName: event['fileName'] as String? ?? '',
            fullPath: event['fullPath'] as String?,
            progress: (event['progress'] as num?)?.toDouble(),
            receivedBytes: (event['receivedBytes'] as num?)?.toInt(),
            totalBytes: (event['totalBytes'] as num?)?.toInt(),
            message: event['message'] as String?,
          ),
        );
    }
  }

  BrowserDownloadStatus _parseDownloadStatus(String? status) {
    return switch (status) {
      'completed' => BrowserDownloadStatus.completed,
      'failed' => BrowserDownloadStatus.failed,
      'canceled' => BrowserDownloadStatus.canceled,
      _ => BrowserDownloadStatus.inProgress,
    };
  }

  void _handleNativeError(Object error) {
    if (kDebugMode) {
      debugPrint('CEF event channel error: $error');
    }
  }

  Widget _buildPlaceholder(_EngineViewState state) {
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
                        state.isError ? 'Runtime check' : 'CEF status',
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EngineViewState {
  const _EngineViewState({
    this.headline = 'Preparing CEF.',
    this.detail = 'Attaching the native browser surface.',
    this.isError = false,
  });

  final String headline;
  final String detail;
  final bool isError;

  _EngineViewState copyWith({
    String? headline,
    String? detail,
    bool? isError,
  }) {
    return _EngineViewState(
      headline: headline ?? this.headline,
      detail: detail ?? this.detail,
      isError: isError ?? this.isError,
    );
  }
}
