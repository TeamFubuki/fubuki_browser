import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/address_suggestion.dart';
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

  testWidgets('does not request suggestions for an empty address field', (
    WidgetTester tester,
  ) async {
    final addressController = TextEditingController();
    final addressFocusNode = FocusNode();
    var requestCount = 0;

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
            onSuggestionsRequested: (_) async {
              requestCount += 1;
              return const [];
            },
          ),
        ),
      ),
    );

    addressFocusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(requestCount, 0);
  });

  testWidgets('dismisses suggestions when tapping outside the overlay', (
    WidgetTester tester,
  ) async {
    final addressController = TextEditingController(text: 'exa');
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
            onSuggestionsRequested: (_) async => const [
              AddressSuggestion(
                title: 'Example',
                url: 'https://example.com',
                type: AddressSuggestionType.history,
              ),
            ],
          ),
        ),
      ),
    );

    addressFocusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('Example'), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await tester.pump();

    expect(find.text('Example'), findsNothing);
    expect(addressFocusNode.hasFocus, isFalse);
  });

  testWidgets('selects a suggestion with keyboard navigation', (
    WidgetTester tester,
  ) async {
    final addressController = TextEditingController(text: 'exa');
    final addressFocusNode = FocusNode();
    String? submitted;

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
            onSubmit: (value) {
              submitted = value;
            },
            onBack: () {},
            onForward: () {},
            onReload: () {},
            onToggleBookmark: null,
            onOpenMenu: () {},
            isBookmarked: false,
            onSuggestionsRequested: (_) async => const [
              AddressSuggestion(
                title: 'Example',
                url: 'https://example.com',
                type: AddressSuggestionType.history,
              ),
              AddressSuggestion(
                title: 'Example Org',
                url: 'https://example.org',
                type: AddressSuggestionType.bookmark,
              ),
            ],
          ),
        ),
      ),
    );

    addressFocusNode.requestFocus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(submitted, 'https://example.org');
    expect(find.text('Example Org'), findsNothing);
    expect(addressFocusNode.hasFocus, isFalse);
  });
}
