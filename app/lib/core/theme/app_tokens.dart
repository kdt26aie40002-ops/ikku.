import 'package:flutter/painting.dart';

/// 余白。画面の左右は [page]、要素の間は [xs]〜[xxl] を使う。
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double page = 20;
}

/// 角丸。
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
}

/// アニメーションの長さ。控えめで自然な動きにする。
abstract final class AppDurations {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 450);
}

/// 数字の幅をそろえる（カウントダウンがガタつかないように）。
const tabularFigures = [FontFeature.tabularFigures()];
