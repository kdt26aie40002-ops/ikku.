import 'package:flutter/foundation.dart';

import 'app_user.dart';
import 'poem.dart';

/// 「強制ここで一句！」のイベント。時刻はすべてサーバーが決めた値。
@immutable
class Challenge {
  const Challenge({
    required this.id,
    required this.roomId,
    required this.triggeredBy,
    required this.startedAt,
    required this.endsAt,
    required this.nextAvailableAt,
  });

  final String id;
  final String roomId;

  /// 発動した人。
  final AppUser triggeredBy;
  final DateTime startedAt;

  /// 投稿の締め切り。この時刻に全員の川柳が一斉公開される。
  final DateTime endsAt;

  /// このルームで次に発動できる時刻（発動制限）。
  final DateTime nextAvailableAt;

  Duration get duration => endsAt.difference(startedAt);

  bool isActiveAt(DateTime now) => now.isBefore(endsAt);

  Duration remainingAt(DateTime now) =>
      isActiveAt(now) ? endsAt.difference(now) : Duration.zero;
}

/// 誰が投稿済みか。投稿内容は含まない（イベント中も見てよい情報だけ）。
@immutable
class Submission {
  const Submission({required this.userId, required this.submittedAt});

  final String userId;
  final DateTime submittedAt;
}

/// ルームのタイムラインに並べる、終了済みのイベントと公開された川柳。
@immutable
class ChallengeFeedItem {
  const ChallengeFeedItem({required this.challenge, required this.poems});

  final Challenge challenge;
  final List<Poem> poems;
}

/// 「強制ここで一句！」ボタンの状態。表示用で、発動できるかの最終判定はサーバーが行う。
sealed class TriggerAvailability {
  const TriggerAvailability();

  factory TriggerAvailability.of(Challenge? latest, DateTime now) {
    if (latest == null) return const TriggerAvailable();
    if (latest.isActiveAt(now)) return TriggerActive(latest);
    if (now.isBefore(latest.nextAvailableAt)) {
      return TriggerCoolingDown(latest.nextAvailableAt);
    }
    return const TriggerAvailable();
  }
}

/// 発動できる。
final class TriggerAvailable extends TriggerAvailability {
  const TriggerAvailable();
}

/// イベント開催中。
final class TriggerActive extends TriggerAvailability {
  const TriggerActive(this.challenge);

  final Challenge challenge;
}

/// 発動制限中。
final class TriggerCoolingDown extends TriggerAvailability {
  const TriggerCoolingDown(this.availableAt);

  final DateTime availableAt;
}
