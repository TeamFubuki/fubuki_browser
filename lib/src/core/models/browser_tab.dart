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
  });

  final String id;
  final String title;
  final String url;
  final String faviconUrl;
  final bool isLoading;
  final double progress;
  final bool showNewTabPage;

  factory BrowserTab.create({String? homepage}) {
    return BrowserTab(
      id: const Uuid().v4(),
      title: 'New Tab',
      url: homepage ?? '',
      faviconUrl: '',
      isLoading: false,
      progress: 0,
      showNewTabPage: homepage == null || homepage.isEmpty,
    );
  }

  BrowserTab copyWith({
    String? title,
    String? url,
    String? faviconUrl,
    bool? isLoading,
    double? progress,
    bool? showNewTabPage,
  }) {
    return BrowserTab(
      id: id,
      title: title ?? this.title,
      url: url ?? this.url,
      faviconUrl: faviconUrl ?? this.faviconUrl,
      isLoading: isLoading ?? this.isLoading,
      progress: progress ?? this.progress,
      showNewTabPage: showNewTabPage ?? this.showNewTabPage,
    );
  }
}
