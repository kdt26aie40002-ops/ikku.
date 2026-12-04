import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// 画面の配色。通常の画面（白基調）と「強制ここで一句！」画面（黒基調）で切り替える。
///
/// 共通コンポーネントは `context.palette` から色を取るので、どちらの画面でもそのまま使える。
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.cardShadow,
  });

  static const light = AppPalette(
    brightness: Brightness.light,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    border: AppColors.border,
    text: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    primary: AppColors.ink,
    onPrimary: AppColors.white,
    cardShadow: [
      BoxShadow(color: Color(0x0D000000), blurRadius: 18, offset: Offset(0, 6)),
    ],
  );

  static const event = AppPalette(
    brightness: Brightness.dark,
    background: AppColors.eventBackground,
    surface: AppColors.eventSurface,
    surfaceMuted: AppColors.eventSurfaceMuted,
    border: AppColors.eventBorder,
    text: AppColors.white,
    textSecondary: AppColors.eventTextSecondary,
    textTertiary: AppColors.eventTextTertiary,
    primary: AppColors.white,
    onPrimary: AppColors.ink,
    cardShadow: [],
  );

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;

  /// ボタンなど、いちばん目立たせたい色（通常は黒、イベント画面は白）。
  final Color primary;
  final Color onPrimary;
  final List<BoxShadow> cardShadow;

  bool get isDark => brightness == Brightness.dark;

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? text,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    List<BoxShadow>? cardShadow,
  }) {
    return AppPalette(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      border: mix(border, other.border),
      text: mix(text, other.text),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
