import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/ui/widgets/command_bar.dart';

void main() {
  testWidgets('filters entries and executes the selected result with keyboard',
      (
    WidgetTester tester,
  ) async {
    final executed = <String>[];

    List<FubukiCommandBarEntry> entriesBuilder(String query) {
      final entries = [
        const FubukiCommandBarEntry(
          id: 'command:new_tab',
          title: 'Open new tab',
          subtitle: 'Cmd/Ctrl+T',
          type: FubukiCommandBarEntryType.command,
          icon: Icons.add_box_rounded,
        ),
        const FubukiCommandBarEntry(
          id: 'tab:github',
          title: 'GitHub',
          subtitle: 'https://github.com',
          type: FubukiCommandBarEntryType.tab,
          icon: Icons.tab_rounded,
        ),
        const FubukiCommandBarEntry(
          id: 'search:flutter',
          title: 'Search with current engine',
          subtitle: 'flutter',
          type: FubukiCommandBarEntryType.search,
          icon: Icons.search_rounded,
        ),
      ];

      if (query.isEmpty) {
        return entries;
      }

      return entries
          .where(
            (entry) =>
                entry.title.toLowerCase().contains(query.toLowerCase()) ||
                (entry.subtitle?.toLowerCase().contains(query.toLowerCase()) ??
                    false),
          )
          .toList();
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            entriesBuilder: entriesBuilder,
            entryTypeLabelBuilder: (type) => type.name,
            onExecute: (entry) async {
              executed.add(entry.id);
            },
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Open new tab'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'git');
    await tester.pump();

    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('Open new tab'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['tab:github']);
  });

  testWidgets('supports arrow navigation and escape to close', (
    WidgetTester tester,
  ) async {
    final executed = <String>[];
    var closed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            entriesBuilder: (_) => const [
              FubukiCommandBarEntry(
                id: 'first',
                title: 'First',
                type: FubukiCommandBarEntryType.command,
                icon: Icons.looks_one_rounded,
              ),
              FubukiCommandBarEntry(
                id: 'second',
                title: 'Second',
                type: FubukiCommandBarEntryType.command,
                icon: Icons.looks_two_rounded,
              ),
            ],
            entryTypeLabelBuilder: (type) => type.name,
            onExecute: (entry) async {
              executed.add(entry.id);
            },
            onClose: () {
              closed = true;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(executed, ['second']);
    expect(closed, isTrue);
  });
}
