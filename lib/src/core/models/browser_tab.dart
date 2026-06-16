import 'package:uuid/uuid.dart';

class BrowserTab {
  const BrowserTab({
    required this.id,
    required this.title,
    required this.url,
    required this.faviconUrl,
    required this.isLoading,
    required this.progress,
    required this.showNewTabPage,
    required this.canGoBack,
    required this.canGoForward,
    this.errorText,
    this.failedUrl,
    this.errorCode,
  });

  final String id;
  final String title;
  final String url;
  final String faviconUrl;
  final bool isLoading;
  final double progress;
  final bool showNewTabPage;
  final bool canGoBack;
  final bool canGoForward;
  final String? errorText;
  final String? failedUrl;
  final int? errorCode;

  factory BrowserTab.create({String? homepage}) {
    return BrowserTab(
      id: const Uuid().v4(),
      title: 'New Tab',
      url: homepage ?? '',
      faviconUrl: '',
      isLoading: false,
      progress: 0,
      showNewTabPage: homepage == null || homepage.isEmpty,
      canGoBack: false,
      canGoForward: false,
      errorText: null,
      failedUrl: null,
      errorCode: null,
    );
  }

  BrowserTab copyWith({
    String? title,
    String? url,
    String? faviconUrl,
    bool? isLoading,
    double? progress,
    bool? showNewTabPage,
    bool? canGoBack,
    bool? canGoForward,
    Object? errorText = _sentinel,
    Object? failedUrl = _sentinel,
    Object? errorCode = _sentinel,
  }) {
    return BrowserTab(
      id: id,
      title: title ?? this.title,
      url: url ?? this.url,
      faviconUrl: faviconUrl ?? this.faviconUrl,
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      showNewTabPage: showNewTabPage ?? this.showNewTabPage,
      canGoBack: canGoBack ?? this.canGoBack,
      canGoForward: canGoForward ?? this.canGoForward,
      errorText: identical(errorText, _sentinel)
          ? this.errorText
          : errorText as String?,
      failedUrl: identical(failedUrl, _sentinel)
          ? this.failedUrl
          : failedUrl as String?,
      errorCode:
          identical(errorCode, _sentinel) ? this.errorCode : errorCode as int?,
    );
  }
}

const Object _sentinel = Object();
