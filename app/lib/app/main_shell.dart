import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_palette.dart';
import '../core/widgets/unread_badge.dart';
import '../data/providers.dart';

/// 下部ナビゲーション（ホーム・ルーム・メッセージ・マイページ）付きの外枠。
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    _Tab('ホーム', Icons.home_outlined, Icons.home_rounded),
    _Tab('ルーム', Icons.people_outline_rounded, Icons.people_rounded),
    _Tab('メッセージ', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
    _Tab('マイページ', Icons.person_outline_rounded, Icons.person_rounded),
  ];
  static const _messagesTab = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final unread = ref.watch(totalUnreadProvider);
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (final (index, tab) in _tabs.indexed)
                  Expanded(
                    child: _TabButton(
                      tab: tab,
                      selected: index == shell.currentIndex,
                      badge: index == _messagesTab ? unread : 0,
                      // 表示中のタブをもう一度押すと、そのタブの最初の画面に戻る
                      onTap: () => shell.goBranch(
                        index,
                        initialLocation: index == shell.currentIndex,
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

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.text : palette.textTertiary;
    return Semantics(
      button: true,
      selected: selected,
      label: badge > 0 ? '${tab.label} 未読$badge件' : tab.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                BadgedIcon(
                  count: badge,
                  icon: Icon(
                    selected ? tab.selectedIcon : tab.icon,
                    size: 26,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: color,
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
