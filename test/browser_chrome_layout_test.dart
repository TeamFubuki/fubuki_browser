import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/browser_tab.dart';
import 'package:fubuki_browser/src/ui/widgets/browser_toolbar.dart';
import 'package:fubuki_browser/src/ui/widgets/tab_strip.dart';

void main() {
  testWidgets('horizontal chrome stays stable with multiple tabs and long URL',
      (
    WidgetTester tester,
  ) async {
    final addressController = TextEditingController(
      text:
          'https://example.com/this/is/a/very/long/path/that/should/stay/contained?query=with-a-very-long-value',
    );
    final addressFocusNode = FocusNode();
    addTearDown(addressController.dispose);
    addTearDown(addressFocusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 920,
            child: Column(
              children: [
                TabStrip(
                  tabs: [
                    BrowserTab.create().copyWith(title: 'Search'),
                    BrowserTab.create().copyWith(
                      title: 'A very long page title for layout verification',
                    ),
                    BrowserTab.create().copyWith(title: 'Docs'),
                  ],
                  activeTabId: null,
                  leadingInset: 72,
                  vertical: false,
                  newTabLabel: 'New tab',
                  onAddTab: () {},
                  onCloseTab: (_) {},
                  onSelectTab: (_) {},
                  onReorderTab: null,
                ),
                const SizedBox(height: 6),
                BrowserToolbar(
                  addressController: addressController,
                  addressFocusNode: addressFocusNode,
                  onSubmit: (_) {},
                  onBack: () {},
                  onForward: () {},
                  onReload: () {},
                  onToggleBookmark: null,
                  onOpenMenu: () {},
                  isBookmarked: false,
                  onSuggestionsRequested: (_) async => [],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(TabStrip), findsOneWidget);
    expect(find.byType(BrowserToolbar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vertical tab strip stays stable with several tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 260,
            height: 540,
            child: TabStrip(
              tabs: [
                BrowserTab.create().copyWith(title: 'Home'),
                BrowserTab.create().copyWith(title: 'Reference'),
                BrowserTab.create().copyWith(
                  title: 'Long vertical tab title for density check',
                ),
                BrowserTab.create().copyWith(title: 'Notes'),
              ],
              activeTabId: null,
              leadingInset: 0,
              vertical: true,
              newTabLabel: 'New tab',
              onAddTab: () {},
              onCloseTab: (_) {},
              onSelectTab: (_) {},
              onReorderTab: null,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(FilledButton), findsOneWidget);
    expect(
        find.text('Long vertical tab title for density check'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
