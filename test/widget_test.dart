import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/ui/widgets/new_tab_page.dart';

void main() {
  testWidgets('new tab page renders and submits search text', (
    WidgetTester tester,
  ) async {
    String? submitted;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewTabPage(
            onSearch: (value) {
              submitted = value;
            },
          ),
        ),
      ),
    );

    expect(find.text('Fubuki Browser'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search the web'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fubuki browser');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(submitted, 'fubuki browser');
  });
}
