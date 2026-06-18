import 'dart:async';

import 'package:flutter/gestures.dart' as gestures;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

enum FubukiCommandBarEntryType {
  command,
  tab,
  bookmark,
  history,
  url,
  search,
}

class FubukiCommandBarEntry {
  const FubukiCommandBarEntry({
    required this.id,
    required this.title,
    required this.type,
    required this.icon,
    this.subtitle,
  });

  final String id;
  final String title;
  final String? subtitle;
  final FubukiCommandBarEntryType type;
  final IconData icon;
}

class FubukiCommandBar extends StatefulWidget {
  const FubukiCommandBar({
    super.key,
    required this.title,
    required this.hintText,
    required this.emptyText,
    required this.executionErrorText,
    required this.entriesBuilder,
    required this.entryTypeLabelBuilder,
    required this.onExecute,
    required this.onClose,
  });

  final String title;
  final String hintText;
  final String emptyText;
  final String executionErrorText;
  final List<FubukiCommandBarEntry> Function(String query) entriesBuilder;
  final String Function(FubukiCommandBarEntryType type) entryTypeLabelBuilder;
  final Future<void> Function(FubukiCommandBarEntry entry) onExecute;
  final VoidCallback onClose;

  @override
  State<FubukiCommandBar> createState() => _FubukiCommandBarState();
}

class _FubukiCommandBarState extends State<FubukiCommandBar> {
  static const Duration _keyboardHoverSelectionSuppressionDuration = Duration(
    milliseconds: 250,
  );
  static const Duration _pointerScrollHoverSelectionSuppressionDuration =
      Duration(milliseconds: 180);
  static const Duration _selectionScrollAnimationDuration = Duration(
    milliseconds: 120,
  );

  final TextEditingController _queryController = TextEditingController();
  final FocusNode _queryFocusNode = FocusNode(debugLabel: 'command-bar-query');
  final ScrollController _resultsScrollController = ScrollController();
  final Map<String, GlobalKey> _entryKeys = <String, GlobalKey>{};
  bool _isExecuting = false;
  String? _errorText;
  DateTime? _lastKeyboardSelectionAt;
  DateTime? _lastPointerScrollAt;

  @override
  void initState() {
    super.initState();
    _queryController.addListener(_handleQueryChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _queryFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _queryController.removeListener(_handleQueryChanged);
    _queryController.dispose();
    _queryFocusNode.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  int _selectedIndex = 0;

  void _handleQueryChanged() {
    setState(() {
      _selectedIndex = 0;
      _errorText = null;
    });
    _scheduleRevealSelectedEntry();
  }

  bool get _isComposing {
    final composing = _queryController.value.composing;
    return composing.isValid && !composing.isCollapsed;
  }

  Future<void> _executeEntry(FubukiCommandBarEntry entry) async {
    if (_isExecuting) {
      return;
    }
    setState(() {
      _isExecuting = true;
      _errorText = null;
    });
    try {
      await widget.onExecute(entry);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorText = widget.executionErrorText;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isExecuting = false;
        });
      }
    }
  }

  void _updateSelectedIndex(
    int nextIndex, {
    _KeyboardScrollDirection? scrollDirection,
  }) {
    setState(() {
      _selectedIndex = nextIndex;
    });
    _scheduleRevealSelectedEntry(scrollDirection: scrollDirection);
  }

  void _syncSelectedIndex(int entryCount) {
    if (entryCount == 0) {
      _selectedIndex = 0;
      return;
    }
    if (_selectedIndex < 0) {
      _selectedIndex = 0;
      return;
    }
    if (_selectedIndex >= entryCount) {
      _selectedIndex = entryCount - 1;
    }
  }

  bool _shouldIgnoreHoverSelection() {
    final lastKeyboardSelectionAt = _lastKeyboardSelectionAt;
    if (lastKeyboardSelectionAt != null &&
        DateTime.now().difference(lastKeyboardSelectionAt) <
            _keyboardHoverSelectionSuppressionDuration) {
      return true;
    }
    final lastPointerScrollAt = _lastPointerScrollAt;
    if (lastPointerScrollAt != null &&
        DateTime.now().difference(lastPointerScrollAt) <
            _pointerScrollHoverSelectionSuppressionDuration) {
      return true;
    }
    return false;
  }

  void _selectFromKeyboard(
    int nextIndex, {
    required _KeyboardScrollDirection scrollDirection,
  }) {
    _lastKeyboardSelectionAt = DateTime.now();
    _updateSelectedIndex(nextIndex, scrollDirection: scrollDirection);
  }

  void _selectFromPointer(int nextIndex) {
    if (_shouldIgnoreHoverSelection() || nextIndex == _selectedIndex) {
      return;
    }
    _updateSelectedIndex(nextIndex);
  }

  void _markPointerScrollActivity() {
    _lastPointerScrollAt = DateTime.now();
  }

  void _scheduleRevealSelectedEntry({
    _KeyboardScrollDirection? scrollDirection,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final entries = widget.entriesBuilder(_queryController.text.trim());
      if (entries.isEmpty ||
          _selectedIndex < 0 ||
          _selectedIndex >= entries.length) {
        return;
      }
      final key = _entryKeys[entries[_selectedIndex].id];
      final itemContext = key?.currentContext;
      if (itemContext == null || !_resultsScrollController.hasClients) {
        return;
      }
      final itemRenderObject = itemContext.findRenderObject();
      if (itemRenderObject is! RenderObject) {
        return;
      }
      final viewport = RenderAbstractViewport.maybeOf(itemRenderObject);
      if (viewport == null) {
        return;
      }
      final currentOffset = _resultsScrollController.offset;
      final leadingOffset =
          viewport.getOffsetToReveal(itemRenderObject, 0.0).offset;
      final trailingOffset =
          viewport.getOffsetToReveal(itemRenderObject, 1.0).offset;
      var nextOffset = currentOffset;

      if (scrollDirection == _KeyboardScrollDirection.up) {
        nextOffset = leadingOffset;
      } else if (scrollDirection == _KeyboardScrollDirection.down) {
        nextOffset = trailingOffset;
      } else {
        if (leadingOffset < currentOffset) {
          nextOffset = leadingOffset;
        } else if (trailingOffset > currentOffset) {
          nextOffset = trailingOffset;
        }
      }

      final position = _resultsScrollController.position;
      final clampedOffset = (nextOffset.clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ) as num)
          .toDouble();
      if ((clampedOffset - currentOffset).abs() < 0.5) {
        return;
      }
      _resultsScrollController.animateTo(
        clampedOffset,
        duration: _selectionScrollAnimationDuration,
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final entries = widget.entriesBuilder(_queryController.text.trim());
    _syncSelectedIndex(entries.length);

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.escape):
            const _CommandBarKeyIntent(_CommandBarKeyAction.close),
        const SingleActivator(LogicalKeyboardKey.arrowDown):
            const _CommandBarKeyIntent(_CommandBarKeyAction.next),
        const SingleActivator(LogicalKeyboardKey.arrowUp):
            const _CommandBarKeyIntent(_CommandBarKeyAction.previous),
        const SingleActivator(LogicalKeyboardKey.enter):
            const _CommandBarKeyIntent(_CommandBarKeyAction.execute),
        const SingleActivator(LogicalKeyboardKey.numpadEnter):
            const _CommandBarKeyIntent(_CommandBarKeyAction.execute),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _CommandBarKeyIntent: CallbackAction<_CommandBarKeyIntent>(
            onInvoke: (intent) {
              _handleCommandBarAction(intent.action, entries);
              return null;
            },
          ),
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 760,
            minWidth: 320,
          ),
          child: Material(
            color: Colors.transparent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.98),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.82),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          widget.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.74,
                          ),
                        ),
                      ),
                      child: TextField(
                        controller: _queryController,
                        focusNode: _queryFocusNode,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: widget.hintText,
                          border: InputBorder.none,
                          suffixIcon: _isExecuting
                              ? Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                        ),
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _errorText!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: entries.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 28),
                                child: Text(
                                  widget.emptyText,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : Listener(
                              onPointerSignal: (event) {
                                if (event is gestures.PointerSignalEvent) {
                                  _markPointerScrollActivity();
                                }
                              },
                              child: NotificationListener<ScrollNotification>(
                                onNotification: (notification) {
                                  if ((notification
                                              is ScrollStartNotification &&
                                          notification.dragDetails != null) ||
                                      (notification
                                              is ScrollUpdateNotification &&
                                          notification.dragDetails != null)) {
                                    _markPointerScrollActivity();
                                  }
                                  return false;
                                },
                                child: ListView.builder(
                                  controller: _resultsScrollController,
                                  primary: false,
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: entries.length,
                                  itemBuilder: (context, index) {
                                    final entry = entries[index];
                                    final selected = index == _selectedIndex;
                                    final entryKey = _entryKeys.putIfAbsent(
                                      entry.id,
                                      GlobalKey.new,
                                    );
                                    return _CommandBarListTile(
                                      key: entryKey,
                                      entry: entry,
                                      selected: selected,
                                      typeLabel: widget.entryTypeLabelBuilder(
                                        entry.type,
                                      ),
                                      onHover: () => _selectFromPointer(index),
                                      onTap: () {
                                        _updateSelectedIndex(index);
                                        unawaited(_executeEntry(entry));
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  KeyEventResult _handleCommandBarAction(
    _CommandBarKeyAction action,
    List<FubukiCommandBarEntry> entries,
  ) {
    switch (action) {
      case _CommandBarKeyAction.close:
        widget.onClose();
        return KeyEventResult.handled;
      case _CommandBarKeyAction.next:
        if (entries.isEmpty) {
          return KeyEventResult.handled;
        }
        _selectFromKeyboard(
          (_selectedIndex + 1) % entries.length,
          scrollDirection: _KeyboardScrollDirection.down,
        );
        return KeyEventResult.handled;
      case _CommandBarKeyAction.previous:
        if (entries.isEmpty) {
          return KeyEventResult.handled;
        }
        _selectFromKeyboard(
          (_selectedIndex - 1 + entries.length) % entries.length,
          scrollDirection: _KeyboardScrollDirection.up,
        );
        return KeyEventResult.handled;
      case _CommandBarKeyAction.execute:
        if (entries.isEmpty || _isComposing) {
          return KeyEventResult.handled;
        }
        unawaited(_executeEntry(entries[_selectedIndex]));
        return KeyEventResult.handled;
    }
  }
}

enum _CommandBarKeyAction { close, next, previous, execute }

enum _KeyboardScrollDirection { up, down }

class _CommandBarKeyIntent extends Intent {
  const _CommandBarKeyIntent(this.action);

  final _CommandBarKeyAction action;
}

class _CommandBarListTile extends StatelessWidget {
  const _CommandBarListTile({
    super.key,
    required this.entry,
    required this.selected,
    required this.typeLabel,
    required this.onHover,
    required this.onTap,
  });

  final FubukiCommandBarEntry entry;
  final bool selected;
  final String typeLabel;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (_) => onHover(),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? colorScheme.primaryContainer.withValues(alpha: 0.88)
                  : colorScheme.surfaceContainerLow.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? colorScheme.primary.withValues(alpha: 0.34)
                    : colorScheme.outlineVariant.withValues(alpha: 0.36),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.primary.withValues(alpha: 0.12)
                        : colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    entry.icon,
                    size: 18,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (entry.subtitle != null && entry.subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            entry.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.surface.withValues(alpha: 0.84)
                        : colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.78,
                          ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      typeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
