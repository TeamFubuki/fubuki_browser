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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFECEFF3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            SizedBox(width: leadingInset),
            Expanded(
              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                scrollDirection: Axis.horizontal,
                itemCount: tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final tab = tabs[index];
                  final selected = tab.id == activeTabId;
                  return InkWell(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    onTap: () => onSelectTab(tab.id),
                    child: Ink(
                      width: 220,
                      decoration: BoxDecoration(
                        color:
                            selected ? Colors.white : const Color(0xFFD9DEE7),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            if (tab.isLoading)
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF5F6368),
                                ),
                              )
                            else
                              const Icon(
                                Icons.public,
                                size: 16,
                                color: Color(0xFF5F6368),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _tabLabel(tab, index),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF202124),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => onCloseTab(tab.id),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Color(0xFF5F6368),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      color: const Color(0xFF5F6368),
      style: IconButton.styleFrom(
        minimumSize: const Size(36, 36),
        backgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
