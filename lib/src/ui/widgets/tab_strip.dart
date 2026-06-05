import 'package:flutter/material.dart';

import '../../core/models/browser_tab.dart';

class TabStrip extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.leadingInset,
    required this.vertical,
    required this.newTabLabel,
    required this.onAddTab,
    required this.onCloseTab,
    required this.onSelectTab,
    required this.onOpenMenu,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final double leadingInset;
  final bool vertical;
  final String newTabLabel;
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
      child: vertical ? _buildVertical(context) : _buildHorizontal(context),
    );
  }

  Widget _buildHorizontal(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: leadingInset),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                return _TabItem(
                  tab: tab,
                  selected: tab.id == activeTabId,
                  vertical: false,
                  onTap: () => onSelectTab(tab.id),
                  onClose: () => onCloseTab(tab.id),
                  label: _tabLabel(tab, index),
                );
              },
            ),
          ),
          _ChromeTopButton(
            icon: Icons.add_rounded,
            tooltip: newTabLabel,
            onPressed: onAddTab,
          ),
          _ChromeTopButton(
            icon: Icons.menu_rounded,
            tooltip: 'Menu',
            onPressed: onOpenMenu,
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }

  Widget _buildVertical(BuildContext context) {
    return SizedBox(
      width: 250,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAddTab,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(newTabLabel),
                  ),
                ),
                const SizedBox(width: 8),
                _ChromeTopButton(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onPressed: onOpenMenu,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(10),
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                return _TabItem(
                  tab: tab,
                  selected: tab.id == activeTabId,
                  vertical: true,
                  onTap: () => onSelectTab(tab.id),
                  onClose: () => onCloseTab(tab.id),
                  label: _tabLabel(tab, index),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _tabLabel(BrowserTab tab, int index) {
    final title = tab.title.trim();
    if (title.isEmpty || title == 'New Tab') {
      return '${newTabLabel.isEmpty ? 'Tab' : newTabLabel} ${index + 1}';
    }
    return title;
  }
}

class _ChromeTopButton extends StatelessWidget {
  const _ChromeTopButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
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
    required this.selected,
    required this.vertical,
    required this.onTap,
    required this.onClose,
    required this.label,
  });

  final BrowserTab tab;
  final bool selected;
  final bool vertical;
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
        width: widget.vertical ? double.infinity : 236,
        height: widget.vertical ? 58 : double.infinity,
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
                    offset: const Offset(0, 3),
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
                left: widget.vertical ? 0 : 16,
                right: widget.vertical ? null : 16,
                top: widget.vertical ? 10 : null,
                bottom: widget.vertical ? 10 : 0,
                child: Container(
                  width: widget.vertical ? 3 : null,
                  height: widget.vertical ? null : 3,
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
    final fallback = Icon(
      Icons.public,
      size: 16,
      color: selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
    );
    final uri = Uri.tryParse(faviconUrl);
    if (uri == null || !uri.hasScheme || faviconUrl.isEmpty) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        faviconUrl,
        width: 16,
        height: 16,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
