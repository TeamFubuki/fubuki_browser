import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/address_suggestion.dart';
import '../localization/app_localizations.dart';

class BrowserToolbar extends StatefulWidget {
  const BrowserToolbar({
    super.key,
    required this.addressController,
    required this.addressFocusNode,
    required this.onSubmit,
    required this.onBack,
    required this.onForward,
    required this.onReload,
    required this.onToggleBookmark,
    required this.onOpenMenu,
    required this.onSuggestionsRequested,
    this.canGoBack = false,
    this.canGoForward = false,
    required this.isBookmarked,
  });

  final TextEditingController addressController;
  final FocusNode addressFocusNode;
  final ValueChanged<String> onSubmit;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback onReload;
  final VoidCallback? onToggleBookmark;
  final VoidCallback onOpenMenu;
  final Future<List<AddressSuggestion>> Function(String) onSuggestionsRequested;
  final bool canGoBack;
  final bool canGoForward;
  final bool isBookmarked;

  @override
  State<BrowserToolbar> createState() => _BrowserToolbarState();
}

class _BrowserToolbarState extends State<BrowserToolbar> {
  List<AddressSuggestion> _suggestions = [];
  int _highlightedSuggestionIndex = -1;
  int _requestId = 0;
  Timer? _debounceTimer;
  static const Duration _debounceDelay = Duration(milliseconds: 120);

  @override
  void initState() {
    super.initState();
    widget.addressController.addListener(_handleAddressChanged);
    widget.addressFocusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant BrowserToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.addressController != widget.addressController) {
      oldWidget.addressController.removeListener(_handleAddressChanged);
      widget.addressController.addListener(_handleAddressChanged);
    }
    if (oldWidget.addressFocusNode != widget.addressFocusNode) {
      oldWidget.addressFocusNode.removeListener(_handleFocusChanged);
      widget.addressFocusNode.addListener(_handleFocusChanged);
    }
  }

  @override
  void dispose() {
    widget.addressController.removeListener(_handleAddressChanged);
    widget.addressFocusNode.removeListener(_handleFocusChanged);
    _debounceTimer?.cancel();
    super.dispose();
  }

  bool get _isShowingSuggestions =>
      widget.addressFocusNode.hasFocus && _suggestions.isNotEmpty;

  void _handleAddressChanged() {
    setState(() {});
    if (!widget.addressFocusNode.hasFocus) {
      return;
    }
    _debounceSuggestions(widget.addressController.text);
  }

  void _handleFocusChanged() {
    setState(() {});
    if (widget.addressFocusNode.hasFocus) {
      _debounceSuggestions(widget.addressController.text);
      return;
    }
    _clearSuggestions();
  }

  void _debounceSuggestions(String query) {
    final trimmed = query.trim();
    _debounceTimer?.cancel();
    if (trimmed.isEmpty) {
      _requestId += 1;
      _clearSuggestions();
      return;
    }
    _debounceTimer = Timer(_debounceDelay, () {
      if (mounted) {
        _fetchSuggestions(trimmed);
      }
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    final requestId = ++_requestId;
    try {
      final suggestions = await widget.onSuggestionsRequested(query);
      if (!mounted || requestId != _requestId) {
        return;
      }
      setState(() {
        _suggestions = suggestions;
        _highlightedSuggestionIndex = suggestions.isEmpty ? -1 : 0;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) {
        return;
      }
      _clearSuggestions();
    }
  }

  void _clearSuggestions() {
    if (_suggestions.isEmpty && _highlightedSuggestionIndex == -1) {
      return;
    }
    setState(() {
      _suggestions = const [];
      _highlightedSuggestionIndex = -1;
    });
  }

  void _selectSuggestion(AddressSuggestion suggestion) {
    widget.addressController.text = suggestion.url;
    widget.addressController.selection = TextSelection.collapsed(
      offset: suggestion.url.length,
    );
    _clearSuggestions();
    widget.onSubmit(suggestion.url);
    widget.addressFocusNode.unfocus();
  }

  KeyEventResult _handleSuggestionKeyEvent(FocusNode _, KeyEvent event) {
    if (!_isShowingSuggestions || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedSuggestionIndex =
            (_highlightedSuggestionIndex + 1) % _suggestions.length;
      });
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedSuggestionIndex =
            (_highlightedSuggestionIndex - 1 + _suggestions.length) %
                _suggestions.length;
      });
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (_highlightedSuggestionIndex >= 0 &&
          _highlightedSuggestionIndex < _suggestions.length) {
        _selectSuggestion(_suggestions[_highlightedSuggestionIndex]);
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _clearSuggestions();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _handleSuggestionKeyEvent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.42),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: _ToolbarRow(
                addressController: widget.addressController,
                addressFocusNode: widget.addressFocusNode,
                onSubmit: widget.onSubmit,
                onBack: widget.canGoBack ? widget.onBack : null,
                onForward: widget.canGoForward ? widget.onForward : null,
                onReload: widget.onReload,
                onToggleBookmark: widget.onToggleBookmark,
                onOpenMenu: widget.onOpenMenu,
                isBookmarked: widget.isBookmarked,
                searchOrEnterAddress: l10n.searchOrEnterAddress,
                backTooltip: l10n.back,
                forwardTooltip: l10n.forward,
                reloadTooltip: l10n.reload,
                addBookmarkTooltip: l10n.addBookmark,
                removeBookmarkTooltip: l10n.removeBookmark,
                menuTooltip: l10n.menu,
              ),
            ),
          ),
          if (_isShowingSuggestions) ...[
            const SizedBox(height: 6),
            _SuggestionPanel(
              suggestions: _suggestions,
              highlightedIndex: _highlightedSuggestionIndex,
              onSelected: _selectSuggestion,
            ),
          ],
        ],
      ),
    );
  }
}

class _ToolbarRow extends StatelessWidget {
  const _ToolbarRow({
    required this.addressController,
    required this.addressFocusNode,
    required this.onSubmit,
    required this.onBack,
    required this.onForward,
    required this.onReload,
    required this.onToggleBookmark,
    required this.onOpenMenu,
    required this.isBookmarked,
    required this.searchOrEnterAddress,
    required this.backTooltip,
    required this.forwardTooltip,
    required this.reloadTooltip,
    required this.addBookmarkTooltip,
    required this.removeBookmarkTooltip,
    required this.menuTooltip,
  });

  final TextEditingController addressController;
  final FocusNode addressFocusNode;
  final ValueChanged<String> onSubmit;
  final VoidCallback? onBack;
  final VoidCallback? onForward;
  final VoidCallback onReload;
  final VoidCallback? onToggleBookmark;
  final VoidCallback onOpenMenu;
  final bool isBookmarked;
  final String searchOrEnterAddress;
  final String backTooltip;
  final String forwardTooltip;
  final String reloadTooltip;
  final String addBookmarkTooltip;
  final String removeBookmarkTooltip;
  final String menuTooltip;

  @override
  Widget build(BuildContext context) {
    final addressFocused = addressFocusNode.hasFocus;
    final colorScheme = Theme.of(context).colorScheme;
    final iconColor =
        addressFocused ? colorScheme.primary : colorScheme.onSurfaceVariant;
    return Row(
      children: [
        _ToolbarButtonGroup(
          children: [
            _ToolbarButton(
              icon: Icons.arrow_back_rounded,
              tooltip: backTooltip,
              onPressed: onBack,
            ),
            _ToolbarButton(
              icon: Icons.arrow_forward_rounded,
              tooltip: forwardTooltip,
              onPressed: onForward,
            ),
            _ToolbarButton(
              icon: Icons.refresh_rounded,
              tooltip: reloadTooltip,
              onPressed: onReload,
            ),
            _ToolbarButton(
              icon: isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              tooltip:
                  isBookmarked ? removeBookmarkTooltip : addBookmarkTooltip,
              onPressed: onToggleBookmark,
            ),
          ],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            height: 44,
            decoration: BoxDecoration(
              color: addressFocused
                  ? colorScheme.surface
                  : colorScheme.surfaceContainerLowest.withValues(alpha: 0.74),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: addressFocused
                    ? colorScheme.primary
                    : colorScheme.outlineVariant.withValues(alpha: 0.42),
                width: addressFocused ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  child: Icon(
                    _addressLeadingIcon(addressController.text),
                    size: 16,
                    color: iconColor,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: addressController,
                    focusNode: addressFocusNode,
                    onSubmitted: onSubmit,
                    onTapOutside: (_) => addressFocusNode.unfocus(),
                    decoration: InputDecoration(
                      hintText: searchOrEnterAddress,
                      isDense: true,
                      filled: true,
                      fillColor: Colors.transparent,
                      hintStyle: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 12,
                      ),
                    ),
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 18,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.9),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _ToolbarButton(
                    icon: Icons.menu_rounded,
                    tooltip: menuTooltip,
                    onPressed: onOpenMenu,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  IconData _addressLeadingIcon(String value) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return Icons.search_rounded;
    }
    if (trimmed.startsWith('https://')) {
      return Icons.lock_outline_rounded;
    }
    if (trimmed.startsWith('http://') || trimmed.contains('.')) {
      return Icons.language_rounded;
    }
    return Icons.search_rounded;
  }
}

class _ToolbarButtonGroup extends StatelessWidget {
  const _ToolbarButtonGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.72),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.standard,
      padding: EdgeInsets.zero,
      icon: Icon(icon, size: 20),
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(40, 40)),
        maximumSize: WidgetStateProperty.all(const Size(40, 40)),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (onPressed == null) {
            return colorScheme.outline;
          }
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.onSurface;
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return colorScheme.onSurfaceVariant;
          }
          return colorScheme.onSurfaceVariant;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (onPressed == null) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.surfaceContainerHighest.withValues(alpha: 0.9);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return colorScheme.surface.withValues(alpha: 0.92);
          }
          return Colors.transparent;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return BorderSide(color: colorScheme.primary, width: 1.1);
          }
          return BorderSide.none;
        }),
        overlayColor: WidgetStateProperty.all(
          colorScheme.shadow.withValues(alpha: 0.06),
        ),
      ),
    );
  }
}

class _SuggestionPanel extends StatelessWidget {
  const _SuggestionPanel({
    required this.suggestions,
    required this.highlightedIndex,
    required this.onSelected,
  });

  final List<AddressSuggestion> suggestions;
  final int highlightedIndex;
  final ValueChanged<AddressSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 260),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            primary: false,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: suggestions.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              thickness: 0.5,
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              indent: 48,
              endIndent: 12,
            ),
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              return _SuggestionTile(
                suggestion: suggestion,
                highlighted: index == highlightedIndex,
                onTap: () => onSelected(suggestion),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.highlighted,
    required this.onTap,
  });

  final AddressSuggestion suggestion;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ColoredBox(
        color: highlighted
            ? colorScheme.primaryContainer.withValues(alpha: 0.55)
            : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                suggestion.icon,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      suggestion.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      suggestion.url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
