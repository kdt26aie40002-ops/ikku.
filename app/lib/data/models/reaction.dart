import 'package:flutter/foundation.dart';

/// リアクションの種類。川柳とメッセージで共通。
///
/// 投票やランキングには使わない（件数を表示するだけ）。
enum ReactionKind {
  laugh('😂', '面白い'),
  clap('👏', 'うまい'),
  fire('🔥', '天才'),
  skull('💀', 'ツボ'),
  heart('❤️', '好き');

  const ReactionKind(this.emoji, this.label);

  final String emoji;
  final String label;
}

/// 1つの川柳（またはメッセージ）に付いたリアクションの集計。
@immutable
class ReactionSummary {
  const ReactionSummary({this.counts = const {}, this.mine = const {}});

  /// (ユーザーID, 種類) の一覧から集計する。
  factory ReactionSummary.fromEntries(
    Iterable<(String userId, ReactionKind kind)> entries, {
    required String? myUserId,
  }) {
    final counts = <ReactionKind, int>{};
    final mine = <ReactionKind>{};
    for (final (userId, kind) in entries) {
      counts[kind] = (counts[kind] ?? 0) + 1;
      if (userId == myUserId) mine.add(kind);
    }
    return ReactionSummary(counts: counts, mine: mine);
  }

  static const empty = ReactionSummary();

  /// 種類ごとの件数。
  final Map<ReactionKind, int> counts;

  /// 自分が付けているリアクション。
  final Set<ReactionKind> mine;

  int countOf(ReactionKind kind) => counts[kind] ?? 0;

  bool isMine(ReactionKind kind) => mine.contains(kind);

  bool get isEmpty => counts.values.every((count) => count == 0);
}
