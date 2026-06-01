import 'package:flutter/material.dart';

import '../../core/models/browser_tab.dart';

class TabStrip extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.onAddTab,
    required this.onSelectTab,
  });

  final List<BrowserTab> tabs;
  final String? activeTabId;
  final VoidCallback onAddTab;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = tabs[index];
                final selected = tab.id == activeTabId;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onSelectTab(tab.id),
                  child: Ink(
                    width: 180,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF111827),
                        width: selected ? 1.2 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          if (tab.isLoading)
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF111827),
                              ),
                            )
                          else
                            const Icon(
                              Icons.web_asset_rounded,
                              size: 16,
                              color: Color(0xFF111827),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _tabLabel(tab, index),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF111827),
                                fontSize: selected ? 14 : 13,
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
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onAddTab,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF111827), width: 1.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF111827),
              size: 22,
            ),
          ),
        ],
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
