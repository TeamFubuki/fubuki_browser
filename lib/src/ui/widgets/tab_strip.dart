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
    this.onReorderTab,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final double leadingInset;
  final bool vertical;
  final String newTabLabel;
  final VoidCallback onAddTab;
  final ValueChanged<String> onCloseTab;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<(int, int)>? onReorderTab;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      child: vertical ? _buildVertical(context) : _buildHorizontal(context),
    );
  }

  Widget _buildHorizontal(BuildContext context) {
    final onReorder = onReorderTab;
    return SizedBox(
      height: 50,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: leadingInset),
          Expanded(
            child: onReorder != null
                ? ReorderableListView(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    scrollDirection: Axis.horizontal,
                    onReorderItem: (oldIndex, newIndex) {
                      onReorder((oldIndex, newIndex));
                    },
                    buildDefaultDragHandles: false,
                    proxyDecorator: (child, index, animation) {
                      return Material(
                        elevation: 4,
                        color: Colors.transparent,
                        child: child,
                      );
                    },
                    children: [
                      for (int index = 0; index < tabs.length; index++)
                        _ReorderableTabItem(
                          key: ValueKey(tabs[index].id),
                          index: index,
                          tab: tabs[index],
                          selected: tabs[index].id == activeTabId,
                          onTap: () => onSelectTab(tabs[index].id),
                          onClose: () => onCloseTab(tabs[index].id),
                          label: _tabLabel(tabs[index], index),
                          dragHandle: true,
                        ),
                    ],
                  )
                : ListView.separated(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    scrollDirection: Axis.horizontal,
                    itemCount: tabs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 4),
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
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildVertical(BuildContext context) {
    return SizedBox(
      width: 236,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAddTab,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(newTabLabel),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(38),
                      elevation: 0,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerLow
                          .withValues(alpha: 0.9),
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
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
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      icon: Icon(icon, size: 18),
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(34, 34)),
        maximumSize: WidgetStateProperty.all(const Size(34, 34)),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.onSurface;
          }
          return colorScheme.onSurfaceVariant;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.surfaceContainerHighest.withValues(alpha: 0.92);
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
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = widget.selected;
    final baseSurface = colorScheme.surfaceContainerHigh;
    final backgroundColor = selected
        ? colorScheme.surface.withValues(alpha: 0.94)
        : (_hovered || _focused
            ? colorScheme.surface.withValues(alpha: 0.72)
            : baseSurface.withValues(alpha: 0.54));
    final borderColor = _focused
        ? colorScheme.primary
        : selected
            ? colorScheme.outlineVariant.withValues(alpha: 0.54)
            : (_hovered
                ? colorScheme.outlineVariant.withValues(alpha: 0.42)
                : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: widget.vertical ? double.infinity : 220,
        height: widget.vertical ? 50 : double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 1),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: borderColor),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: widget.onTap,
                onFocusChange: (focused) {
                  if (_focused != focused) {
                    setState(() => _focused = focused);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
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
                        const SizedBox(width: 8),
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
                              height: 1.15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: widget.onClose,
                          child: Padding(
                            padding: const EdgeInsets.all(5),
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
            if (selected && widget.vertical)
              Positioned(
                left: 0,
                top: 9,
                bottom: 9,
                child: Container(
                  width: 3,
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

class _ReorderableTabItem extends StatelessWidget {
  const _ReorderableTabItem({
    super.key,
    required this.index,
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.onClose,
    required this.label,
    required this.dragHandle,
  });

  final int index;
  final BrowserTab tab;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final String label;
  final bool dragHandle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseSurface = colorScheme.surfaceContainerHigh;
    final backgroundColor = selected
        ? colorScheme.surface.withValues(alpha: 0.94)
        : baseSurface.withValues(alpha: 0.54);
    final borderColor = selected
        ? colorScheme.outlineVariant.withValues(alpha: 0.54)
        : Colors.transparent;

    return ReorderableDragStartListener(
      index: index,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: 220,
        height: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 1),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: borderColor),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Align(
                    alignment: Alignment.center,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (dragHandle)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ReorderableDragStartListener(
                              index: index,
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        if (tab.isLoading)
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
                            faviconUrl: tab.faviconUrl,
                            selected: selected,
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            label,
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
                              height: 1.15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onClose,
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: selected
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
