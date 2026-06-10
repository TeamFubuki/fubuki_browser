import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/models/app_settings.dart';
import '../core/models/origin_permission_decision.dart';

abstract class WebEngineAdapter {
  Future<void> createTab(String tabId);
  Future<void> closeTab(String tabId);
  Future<void> loadUrl(String tabId, String url);
  Future<void> goBack(String tabId);
  Future<void> goForward(String tabId);
  Future<void> reload(String tabId);
  Future<void> stop(String tabId);
  Future<void> openDevTools(String tabId);
  Future<void> chooseDownloadPath(String tabId);
  Future<void> respondToPermissionPrompt(
      String tabId, int promptId, bool allow);
  Future<void> dismissPermissionPrompt(String tabId, int promptId);
  Future<void> syncPermissionDecisions(
      List<OriginPermissionDecision> decisions);
  void updateSettings(AppSettings settings);
  Widget buildView(String tabId);
  Stream<WebEngineEvent> eventsFor(String tabId);
  void dispose();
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

class PermissionPromptRequestedEvent extends WebEngineEvent {
  const PermissionPromptRequestedEvent({
    required this.promptId,
    required this.origin,
    required this.permission,
  });

  final int promptId;
  final String origin;
  final BrowserPermission permission;
}

class EngineFocusChangedEvent extends WebEngineEvent {
  const EngineFocusChangedEvent({required this.focused});

  final bool focused;
}
