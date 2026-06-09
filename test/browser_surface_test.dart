import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/browser_tab.dart';
import 'package:fubuki_browser/src/ui/widgets/browser_surface.dart';

void main() {
  group('BrowserSurface', () {
    testWidgets('shows the new tab page for blank tabs', (
      WidgetTester tester,
    ) async {
      final tab = BrowserTab.create();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              onSearch: (_) {},
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Fubuki Start'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('shows a loading indicator for the active tab', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://loading.example').copyWith(
        showNewTabPage: false,
        isLoading: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              onSearch: (_) {},
              engineViewBuilder: (_) => const ColoredBox(
                color: Colors.white,
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('shows an error panel for failed page loads', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://failed.example').copyWith(
        showNewTabPage: false,
        errorText: 'Not Found',
        failedUrl: 'https://failed.example',
        errorCode: 404,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              onSearch: (_) {},
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('This page could not be loaded'), findsOneWidget);
      expect(find.text('Not Found'), findsOneWidget);
      expect(find.text('Error 404'), findsOneWidget);
      expect(find.text('https://failed.example'), findsOneWidget);
    });

    testWidgets('wires the start page search field to onSearch', (
      WidgetTester tester,
    ) async {
      final tab = BrowserTab.create();
      String? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              onSearch: (value) {
                submitted = value;
              },
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'fubuki browser');
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pump();

      expect(submitted, 'fubuki browser');
    });
  });
}
