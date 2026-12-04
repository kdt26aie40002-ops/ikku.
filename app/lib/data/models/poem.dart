import 'package:flutter/foundation.dart';

import 'app_user.dart';
import 'reaction.dart';

/// 強制イベントで投稿された川柳。1イベントにつき1人1作品。
@immutable
class Poem {
  const Poem({
    required this.id,
    required this.challengeId,
    required this.author,
    required this.lines,
    required this.createdAt,
    this.reactions = ReactionSummary.empty,
  });

  final String id;
  final String challengeId;
  final AppUser author;

  /// 上の句・中の句・下の句。
  final List<String> lines;
  final DateTime createdAt;
  final ReactionSummary reactions;

  static const lineCount = 3;
  static const maxLineLength = 30;

  /// 投稿前の入力チェック。自由な表現を優先し、音数の制限はしない。
  static String? validate(List<String> lines) {
    final trimmed = [for (final line in lines) line.trim()];
    if (trimmed.length != lineCount) return '一句の形が正しくありません';
    if (trimmed.every((line) => line.isEmpty)) return '一句を入力してください';
    if (trimmed.any((line) => line.runes.length > maxLineLength)) {
      return '1行は$maxLineLength文字までです';
    }
    return null;
  }
}
