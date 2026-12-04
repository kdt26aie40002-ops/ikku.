import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// 未読件数の丸いバッジ。0件なら何も出さない。
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final palette = context.palette;
    return Semantics(
      label: '未読$count件',
      child: Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: ExcludeSemantics(
          child: Text(
            count > 99 ? '99+' : '$count',
            style: TextStyle(
              color: palette.onPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// アイコンの右上に未読バッジを重ねる。
class BadgedIcon extends StatelessWidget {
  const BadgedIcon({super.key, required this.icon, required this.count});

  final Widget icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        if (count > 0)
          Positioned(top: -6, right: -10, child: UnreadBadge(count: count)),
      ],
    );
  }
}
