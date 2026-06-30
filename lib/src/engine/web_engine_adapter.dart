import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/models/browser_download.dart';
import '../core/models/app_settings.dart';

abstract class WebEngineAdapter {
  WebEngineCapabilities get capabilities;
  String get runtimeName;
  Future<void> createTab(String tabId);
  Future<void> closeTab(String tabId);
  Future<void> loadUrl(String tabId, String url);
  Future<void> goBack(String tabId);
  Future<void> goForward(String tabId);
  Future<void> reload(String tabId);
  Future<void> stop(String tabId);
  Future<void> openDevTools(String tabId);
  Future<String?> pickDownloadDirectory();
  Future<void> revealDownloadInFolder(String path);
  void updateSettings(AppSettings settings);
  Widget buildView(String tabId);
  Stream<WebEngineEvent> eventsFor(String tabId);
  void dispose();
}

class WebEngineCapabilities {
  const WebEngineCapabilities({
    this.supportsCustomDownloadDirectory = false,
    this.supportsRevealDownloadInFolder = false,
    this.supportsDownloadEvents = false,
  });

  final bool supportsCustomDownloadDirectory;
  final bool supportsRevealDownloadInFolder;
  final bool supportsDownloadEvents;
}

sealed class WebEngineEvent {
  const WebEngineEvent();
}

class PageMetadataChangedEvent extends WebEngineEvent {
  const PageMetadataChangedEvent({this.title, this.url, this.faviconUrl});

  final String? title;
  final String? url;
  final String? faviconUrl;
}

class LoadStateChangedEvent extends WebEngineEvent {
  const LoadStateChangedEvent({required this.isLoading, this.progress});

  final bool isLoading;
  final double? progress;
}

class NavigationStateChangedEvent extends WebEngineEvent {
  const NavigationStateChangedEvent({
    this.canGoBack,
    this.canGoForward,
    this.url,
    this.isLoading,
    this.progress,
  });

  final bool? canGoBack;
  final bool? canGoForward;
  final String? url;
  final bool? isLoading;
  final double? progress;
}

class LoadErrorEvent extends WebEngineEvent {
  const LoadErrorEvent({
    required this.code,
    required this.errorText,
    this.failedUrl,
  });

  final int code;
  final String errorText;
  final String? failedUrl;
}

class PopupRequestedEvent extends WebEngineEvent {
  const PopupRequestedEvent({
    required this.targetUrl,
    this.frameName,
  });

  final String targetUrl;
  final String? frameName;
}

class DownloadStateChangedEvent extends WebEngineEvent {
  const DownloadStateChangedEvent({
    required this.downloadId,
    required this.status,
    required this.fileName,
    this.fullPath,
    this.progress,
    this.receivedBytes,
    this.totalBytes,
    this.message,
  });

  final int downloadId;
  final BrowserDownloadStatus status;
  final String fileName;
  final String? fullPath;
  final double? progress;
  final int? receivedBytes;
  final int? totalBytes;
  final String? message;
}
