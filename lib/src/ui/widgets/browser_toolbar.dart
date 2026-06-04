import 'package:flutter/material.dart';

class BrowserToolbar extends StatefulWidget {
  const BrowserToolbar({
    super.key,
    required this.addressController,
    required this.onSubmit,
    required this.onBack,
    required this.onForward,
    required this.onReload,
    required this.onStop,
    required this.isLoading,
    required this.isBookmarked,
    required this.onToggleBookmark,
  });

  final TextEditingController addressController;
  final ValueChanged<String> onSubmit;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback onReload;
  final VoidCallback onStop;
  final bool isLoading;
  final bool isBookmarked;
  final VoidCallback? onToggleBookmark;

  @override
  State<BrowserToolbar> createState() => _BrowserToolbarState();
}

class _BrowserToolbarState extends State<BrowserToolbar> {
  late final FocusNode _addressFocusNode;

  @override
  void initState() {
    super.initState();
    _addressFocusNode = FocusNode()
      ..addListener(() {
        setState(() {});
      });
  }

  @override
  void dispose() {
    _addressFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final addressFocused = _addressFocusNode.hasFocus;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0F6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6DDE7)),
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
              icon:
                  widget.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
              onPressed: widget.isLoading ? widget.onStop : widget.onReload,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: addressFocused
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xFFFDFEFF),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: addressFocused
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFFD9E1EC),
                    width: addressFocused ? 1.6 : 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F172A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: widget.addressController,
                  focusNode: _addressFocusNode,
                  onSubmitted: widget.onSubmit,
                  decoration: InputDecoration(
                    hintText: 'Search or enter address',
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: Color(0xFF5F6368),
                    ),
                    filled: true,
                    fillColor: Colors.transparent,
                    hintStyle: const TextStyle(
                      color: Color(0xFF64748B),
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
                  style: const TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            _ToolbarButton(
              icon: widget.isBookmarked
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              onPressed: widget.onToggleBookmark,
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
            return const Color(0xFFB6C0CC);
          }
          if (states.contains(WidgetState.pressed)) {
            return const Color(0xFF0F172A);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return const Color(0xFF334155);
          }
          return const Color(0xFF526071);
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (onPressed == null) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.pressed)) {
            return const Color(0xFFD8E0EB);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return const Color(0xFFF8FAFC);
          }
          return Colors.transparent;
        }),
        overlayColor: WidgetStateProperty.all(const Color(0x120F172A)),
      ),
    );
  }
}
