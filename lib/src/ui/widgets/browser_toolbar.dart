import 'package:flutter/material.dart';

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
    required this.onOpenMenu,
  });

  final TextEditingController addressController;
  final FocusNode addressFocusNode;
  final ValueChanged<String> onSubmit;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback onReload;
  final VoidCallback onOpenMenu;

  @override
  State<BrowserToolbar> createState() => _BrowserToolbarState();
}

class _BrowserToolbarState extends State<BrowserToolbar> {
  @override
  void initState() {
    super.initState();
    widget.addressFocusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant BrowserToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.addressFocusNode == widget.addressFocusNode) {
      return;
    }
    oldWidget.addressFocusNode.removeListener(_handleFocusChanged);
    widget.addressFocusNode.addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    widget.addressFocusNode.removeListener(_handleFocusChanged);
    super.dispose();
  }

  void _handleFocusChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final addressFocused = widget.addressFocusNode.hasFocus;
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            _ToolbarButton(
              icon: Icons.arrow_back_rounded,
              onPressed: widget.onBack,
            ),
            _ToolbarButton(
              icon: Icons.arrow_forward_rounded,
              onPressed: widget.onForward,
            ),
            _ToolbarButton(
              icon: Icons.refresh_rounded,
              onPressed: widget.onReload,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: addressFocused
                      ? colorScheme.surface
                      : colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: addressFocused
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    width: addressFocused ? 1.6 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: widget.addressController,
                  focusNode: widget.addressFocusNode,
                  onSubmitted: widget.onSubmit,
                  decoration: InputDecoration(
                    hintText: l10n.searchOrEnterAddress,
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                    ),
                    filled: true,
                    fillColor: Colors.transparent,
                    hintStyle: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w400,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9999),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9999),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9999),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            _ToolbarButton(
              icon: Icons.menu_rounded,
              onPressed: widget.onOpenMenu,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(38, 38)),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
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
            return colorScheme.surfaceContainerHighest;
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return colorScheme.surface;
          }
          return Colors.transparent;
        }),
        overlayColor:
            WidgetStateProperty.all(colorScheme.shadow.withValues(alpha: 0.08)),
      ),
    );
  }
}
