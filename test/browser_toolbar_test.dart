import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/ui/localization/app_localizations.dart';
import 'package:fubuki_browser/src/ui/widgets/browser_toolbar.dart';

void main() {
  testWidgets('toolbar exposes integrated address and action affordances', (
    WidgetTester tester,
  ) async {
    final addressController =
        TextEditingController(text: 'https://example.com');
    final addressFocusNode = FocusNode();

    addTearDown(addressController.dispose);
    addTearDown(addressFocusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserToolbar(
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
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BrowserToolbar), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });

  testWidgets('back and forward buttons follow enabled state', (
    WidgetTester tester,
  ) async {
    final addressController =
        TextEditingController(text: 'https://example.com');
    final addressFocusNode = FocusNode();
    var backCount = 0;
    var forwardCount = 0;

    addTearDown(addressController.dispose);
    addTearDown(addressFocusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserToolbar(
            addressController: addressController,
            addressFocusNode: addressFocusNode,
            canGoBack: false,
            canGoForward: true,
            onSubmit: (_) {},
            onBack: () {
              backCount += 1;
            },
            onForward: () {
              forwardCount += 1;
            },
            onReload: () {},
            onToggleBookmark: null,
            onOpenMenu: () {},
            isBookmarked: false,
            onSuggestionsRequested: (_) async => [],
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pump();

    expect(backCount, 0);
    expect(forwardCount, 1);
  });
}
