import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'pressable.dart';

/// 角丸・柔らかい影のカード。[onTap] を渡すと押せるカードになる。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.color,
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;

  /// 背景色。指定しなければ白（イベント画面ではダークグレー）。
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(radius),
        border: color == null
            ? Border.all(color: palette.border.withValues(alpha: 0.7))
            : null,
        boxShadow: palette.cardShadow,
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return card;
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      pressedScale: 0.98,
      child: card,
    );
  }
}
