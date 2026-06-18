import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/gestures.dart' as gestures;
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
            executionErrorText: 'Execution failed',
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
            executionErrorText: 'Execution failed',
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

  testWidgets('shows execution error and ignores enter during composition', (
    WidgetTester tester,
  ) async {
    final executed = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
            entriesBuilder: (_) => const [
              FubukiCommandBarEntry(
                id: 'url',
                title: 'Open this URL',
                type: FubukiCommandBarEntryType.url,
                icon: Icons.link_rounded,
              ),
            ],
            entryTypeLabelBuilder: (type) => type.name,
            onExecute: (entry) async {
              executed.add(entry.id);
              throw StateError('boom');
            },
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'に',
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, isEmpty);

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: 'https://example.com'),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['url']);
    expect(find.text('Execution failed'), findsOneWidget);
  });

  testWidgets('hovering a result makes it the selected entry', (
    WidgetTester tester,
  ) async {
    final executed = <String>[];
    final gesture =
        await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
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
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    await gesture.addPointer(location: tester.getCenter(find.text('Second')));
    await gesture.moveTo(tester.getCenter(find.text('Second')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['second']);
  });

  testWidgets('arrow navigation scrolls the selected result into view', (
    WidgetTester tester,
  ) async {
    final entries = List.generate(
      24,
      (index) => FubukiCommandBarEntry(
        id: 'entry_$index',
        title: 'Entry $index',
        subtitle: 'https://example.com/$index',
        type: FubukiCommandBarEntryType.history,
        icon: Icons.history_rounded,
      ),
    );
    final executed = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
            entriesBuilder: (_) => entries,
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

    for (var index = 0; index < 12; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump(const Duration(milliseconds: 140));
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['entry_12']);

    final scrollable = tester.widget<Scrollable>(find.byType(Scrollable).last);
    expect(scrollable.controller?.position.pixels ?? 0, greaterThan(0));
  });

  testWidgets('arrow up keeps the selected result reachable', (
    WidgetTester tester,
  ) async {
    final entries = List.generate(
      24,
      (index) => FubukiCommandBarEntry(
        id: 'entry_$index',
        title: 'Entry $index',
        subtitle: 'https://example.com/$index',
        type: FubukiCommandBarEntryType.history,
        icon: Icons.history_rounded,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
            entriesBuilder: (_) => entries,
            entryTypeLabelBuilder: (type) => type.name,
            onExecute: (_) async {},
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    for (var index = 0; index < 12; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump(const Duration(milliseconds: 140));
    }

    final scrollableBefore =
        tester.widget<Scrollable>(find.byType(Scrollable).last);
    final pixelsBefore = scrollableBefore.controller?.position.pixels ?? 0;
    expect(pixelsBefore, greaterThan(0));

    for (var index = 0; index < 5; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump(const Duration(milliseconds: 140));
    }

    final scrollableAfter =
        tester.widget<Scrollable>(find.byType(Scrollable).last);
    final pixelsAfter = scrollableAfter.controller?.position.pixels ?? 0;
    final listRect = tester.getRect(find.byType(ListView));
    final entryRect = tester.getRect(find.text('Entry 7'));

    expect(pixelsAfter, lessThanOrEqualTo(pixelsBefore));
    expect(entryRect.top, greaterThanOrEqualTo(listRect.top));
    expect(entryRect.bottom, lessThanOrEqualTo(listRect.bottom));
  });

  testWidgets('does not execute the same entry repeatedly while running', (
    WidgetTester tester,
  ) async {
    final completer = Completer<void>();
    var executionCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
            entriesBuilder: (_) => const [
              FubukiCommandBarEntry(
                id: 'first',
                title: 'First',
                type: FubukiCommandBarEntryType.command,
                icon: Icons.looks_one_rounded,
              ),
            ],
            entryTypeLabelBuilder: (type) => type.name,
            onExecute: (_) async {
              executionCount += 1;
              await completer.future;
            },
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executionCount, 1);

    completer.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('ignores hover selection immediately after keyboard navigation', (
    WidgetTester tester,
  ) async {
    final executed = <String>[];
    final gesture =
        await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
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
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    await gesture.addPointer(location: tester.getCenter(find.text('First')));
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text('First')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['second']);
  });

  testWidgets('keeps the current selection stable while pointer scrolling', (
    WidgetTester tester,
  ) async {
    final entries = List.generate(
      24,
      (index) => FubukiCommandBarEntry(
        id: 'entry_$index',
        title: 'Entry $index',
        subtitle: 'https://example.com/$index',
        type: FubukiCommandBarEntryType.history,
        icon: Icons.history_rounded,
      ),
    );
    final executed = <String>[];
    final gesture =
        await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FubukiCommandBar(
            title: 'Command Bar',
            hintText: 'Search',
            emptyText: 'No results',
            executionErrorText: 'Execution failed',
            entriesBuilder: (_) => entries,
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

    await gesture.addPointer(location: tester.getCenter(find.text('Entry 0')));
    await gesture.moveTo(tester.getCenter(find.text('Entry 0')));
    await tester.pumpAndSettle();

    tester.binding.handlePointerEvent(
      gestures.PointerScrollEvent(
        position: tester.getCenter(find.byType(ListView)),
        scrollDelta: const Offset(0, 360),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(executed, ['entry_0']);
  });
}
