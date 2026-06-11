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
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BrowserToolbar), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });
}
