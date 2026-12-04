import 'package:flutter/painting.dart';

/// アプリ全体の色。白を基調に、黒・グレーをアクセントにする。
abstract final class AppColors {
  static const ink = Color(0xFF111111);
  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF7F7F8);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF0F0F2);
  static const border = Color(0xFFE6E6E9);
  static const textPrimary = Color(0xFF111111);
  static const textSecondary = Color(0xFF6E6E73);
  static const textTertiary = Color(0xFFA1A1A6);
  static const danger = Color(0xFFE5484D);

  /// PC のブラウザで、スマホ幅に収めた画面の外側に敷く色。
  static const frame = Color(0xFFE9E9EC);

  // 「強制ここで一句！」画面（黒基調）
  static const eventBackground = Color(0xFF0A0A0B);
  static const eventSurface = Color(0xFF18181B);
  static const eventSurfaceMuted = Color(0xFF232327);
  static const eventBorder = Color(0xFF2E2E33);
  static const eventTextSecondary = Color(0xFFA0A0A6);
  static const eventTextTertiary = Color(0xFF6A6A70);
  static const eventUrgent = Color(0xFFFF5A4E);
}
