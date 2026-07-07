import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/browser_tab.dart';
import 'package:fubuki_browser/src/ui/widgets/browser_surface.dart';

void main() {
  testWidgets('mounts only the active engine view and builds tabs lazily', (
    WidgetTester tester,
  ) async {
    final firstTab = _tab('first');
    final secondTab = _tab('second');
    final buildCounts = <String, int>{};

    Widget surface(String activeTabId, List<BrowserTab> tabs) {
      return MaterialApp(
        home: Scaffold(
          body: BrowserSurface(
            tabs: tabs,
            activeTabId: activeTabId,
            settings: AppSettings.defaults(),
            activeDownloads: const [],
            onSearch: (_) {},
            onReload: () {},
            onHome: () {},
            onRevealDownloadInFolder: (_) async => null,
            onDismissDownload: (_) {},
            history: const [],
            bookmarks: const [],
            engineViewBuilder: (tabId) {
              buildCounts[tabId] = (buildCounts[tabId] ?? 0) + 1;
              return Text('view-$tabId');
            },
          ),
        ),
      );
    }

    await tester.pumpWidget(surface(firstTab.id, [firstTab, secondTab]));
    expect(find.text('view-first'), findsOneWidget);
    expect(find.text('view-second'), findsNothing);
    expect(buildCounts[firstTab.id], 1);
    expect(buildCounts[secondTab.id], isNull);

    await tester.pumpWidget(surface(secondTab.id, [firstTab, secondTab]));
    expect(find.text('view-first'), findsNothing);
    expect(find.text('view-second'), findsOneWidget);
    expect(buildCounts[firstTab.id], 1);
    expect(buildCounts[secondTab.id], 1);

    await tester.pumpWidget(surface(firstTab.id, [firstTab, secondTab]));
    expect(find.text('view-first'), findsOneWidget);
    expect(find.text('view-second'), findsNothing);
    expect(buildCounts[firstTab.id], 1);
    expect(buildCounts[secondTab.id], 1);

    final updatedFirstTab = firstTab.copyWith(title: 'updated');
    await tester.pumpWidget(
      surface(updatedFirstTab.id, [updatedFirstTab, secondTab]),
    );
    expect(buildCounts[firstTab.id], 1);
    expect(buildCounts[secondTab.id], 1);
  });
}

BrowserTab _tab(String id) {
  return BrowserTab(
    id: id,
    title: id,
    url: id,
    faviconUrl: '',
    isLoading: false,
    progress: 1,
    showNewTabPage: false,
    canGoBack: false,
    canGoForward: false,
  );
}
