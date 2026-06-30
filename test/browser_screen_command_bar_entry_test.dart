import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/history_entry.dart';
import 'package:fubuki_browser/src/ui/screens/browser_screen.dart';
import 'package:fubuki_browser/src/ui/widgets/command_bar.dart';

void main() {
  test('history command bar entries use the stored row id', () {
    final first = buildHistoryCommandBarEntry(
      HistoryEntry(
        id: 'row_a',
        url: 'https://example.com',
        title: 'Example',
        accessedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    final second = buildHistoryCommandBarEntry(
      HistoryEntry(
        id: 'row_b',
        url: 'https://example.com',
        title: 'Example again',
        accessedAt: DateTime.utc(2026, 1, 2),
      ),
    );

    expect(first.id, 'history:row_a');
    expect(second.id, 'history:row_b');
    expect(first.subtitle, 'https://example.com');
    expect(first.type, FubukiCommandBarEntryType.history);
    expect(first.icon, Icons.history_rounded);
  });
}
