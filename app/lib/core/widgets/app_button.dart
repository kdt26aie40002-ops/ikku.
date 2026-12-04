import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'pressable.dart';

enum AppButtonVariant {
  /// いちばん大事な操作（黒。イベント画面では白）。
  primary,

  /// 補助的な操作（グレー）。
  secondary,

  /// 枠線だけ。
  outline,

  /// 退出・削除など取り消せない操作。
  danger,
}

/// アプリ共通のボタン。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expanded = true,
    this.compact = false,
  });

  final String label;

  /// null のときは押せない状態で表示する。
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;

  /// 横幅いっぱいに広げるか。
  final bool expanded;

  /// 高さを低くするか。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null && !loading;
    final (background, foreground, borderColor) = switch (variant) {
      AppButtonVariant.primary => (palette.primary, palette.onPrimary, null),
      AppButtonVariant.secondary => (palette.surfaceMuted, palette.text, null),
      AppButtonVariant.outline => (Colors.transparent, palette.text, palette.border),
      AppButtonVariant.danger => (
        AppColors.danger.withValues(alpha: 0.1),
        AppColors.danger,
        null,
      ),
    };
    final textStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: foreground,
      fontSize: compact ? 14 : 15,
    );

    final Widget content = loading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 18 : 20, color: foreground),
                const SizedBox(width: AppSpace.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  style: textStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final button = AnimatedOpacity(
      opacity: enabled || loading ? 1 : 0.4,
      duration: AppDurations.fast,
      child: Container(
        height: compact ? 40 : 52,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpace.lg : AppSpace.xl,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(compact ? 12 : 16),
          border: borderColor == null ? null : Border.all(color: borderColor),
        ),
        child: Center(widthFactor: 1, child: content),
      ),
    );

    return Pressable(
      onTap: enabled ? onPressed : null,
      child: expanded ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
