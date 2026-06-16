import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/browser_tab.dart';
import 'package:fubuki_browser/src/ui/widgets/tab_strip.dart';

void main() {
  testWidgets('falls back to the public icon for empty and invalid favicons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabStrip(
            tabs: [
              BrowserTab.create().copyWith(title: 'Empty favicon'),
              BrowserTab.create().copyWith(
                title: 'Invalid favicon',
                faviconUrl: 'not-a-url',
              ),
            ],
            activeTabId: null,
            leadingInset: 0,
            vertical: false,
            newTabLabel: 'New tab',
            onAddTab: () {},
            onCloseTab: (_) {},
            onSelectTab: (_) {},
            onReorderTab: null,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.public), findsNWidgets(2));
  });
}
