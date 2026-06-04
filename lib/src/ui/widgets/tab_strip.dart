import 'package:flutter/material.dart';

import '../../core/models/browser_tab.dart';

class TabStrip extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.leadingInset,
    required this.onAddTab,
    required this.onCloseTab,
    required this.onSelectTab,
    required this.onOpenMenu,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final double leadingInset;
  final VoidCallback onAddTab;
  final ValueChanged<String> onCloseTab;
  final ValueChanged<String> onSelectTab;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: SizedBox(
        height: 58,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: leadingInset),
            Expanded(
              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                scrollDirection: Axis.horizontal,
                itemCount: tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final tab = tabs[index];
                  return _TabItem(
                    tab: tab,
                    index: index,
                    selected: tab.id == activeTabId,
                    onTap: () => onSelectTab(tab.id),
                    onClose: () => onCloseTab(tab.id),
                    label: _tabLabel(tab, index),
                  );
                },
              ),
            ),
            _ChromeTopButton(
              icon: Icons.add_rounded,
              onPressed: onAddTab,
            ),
            _ChromeTopButton(
              icon: Icons.menu_rounded,
              onPressed: onOpenMenu,
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }

  String _tabLabel(BrowserTab tab, int index) {
    final title = tab.title.trim();
    if (title.isEmpty || title == 'New Tab') {
      return 'Tab ${index + 1}';
    }
    return title;
  }
}

class _ChromeTopButton extends StatelessWidget {
  const _ChromeTopButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(38, 38)),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
        ),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.onSurface;
          }
          return colorScheme.onSurfaceVariant;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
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

class _TabItem extends StatefulWidget {
  const _TabItem({
    required this.tab,
    required this.index,
    required this.selected,
    required this.onTap,
    required this.onClose,
    required this.label,
  });

  final BrowserTab tab;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final String label;

  @override
  State<_TabItem> createState() => _TabItemState();
}

class _TabItemState extends State<_TabItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = widget.selected;
    final backgroundColor = selected
        ? colorScheme.surface
        : (_hovered
            ? colorScheme.surfaceContainerHighest
            : colorScheme.surfaceContainerHigh.withValues(alpha: 0.82));
    final borderColor = selected
        ? colorScheme.outlineVariant
        : (_hovered ? colorScheme.outlineVariant : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: 236,
        height: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: colorScheme.shadow.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 3),
                  child: Align(
                    alignment: Alignment.center,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.tab.isLoading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF526071),
                            ),
                          )
                        else
                          _TabFavicon(
                            faviconUrl: widget.tab.faviconUrl,
                            selected: selected,
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.left,
                            strutStyle: const StrutStyle(
                              fontSize: 13,
                              height: 1.1,
                              leading: 0,
                              forceStrutHeight: true,
                            ),
                            style: TextStyle(
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                              color: colorScheme.onSurface,
                              fontSize: 13,
                              height: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: widget.onClose,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: _hovered || selected
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (selected)
              Positioned(
                left: 12,
                right: 12,
                bottom: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabFavicon extends StatelessWidget {
  const _TabFavicon({
    required this.faviconUrl,
    required this.selected,
  });

  final String faviconUrl;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fallbackColor =
        selected ? colorScheme.primary : colorScheme.onSurfaceVariant;
    final normalizedUrl = faviconUrl.trim();

    final parsed = Uri.tryParse(normalizedUrl);
    final isValidHttpUrl = parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty;

    if (!isValidHttpUrl) {
      return Icon(Icons.public, size: 16, color: fallbackColor);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        normalizedUrl,
        width: 16,
        height: 16,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Icon(Icons.public, size: 16, color: fallbackColor);
        },
      ),
    );
  }
}
