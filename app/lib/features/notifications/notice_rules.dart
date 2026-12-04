import 'package:flutter/foundation.dart';

import '../../core/router/routes.dart';
import '../../data/models/room.dart';

enum NoticeKind { challenge, message }

/// 画面上部やブラウザの通知に出すお知らせ。
@immutable
class AppNotice {
  const AppNotice({
    required this.kind,
    required this.title,
    required this.body,
    required this.location,
    required this.tag,
  });

  final NoticeKind kind;
  final String title;
  final String body;

  /// 押したときに開く画面。
  final String location;

  /// 同じ tag のブラウザ通知は置き換わる。
  final String tag;
}

/// ルーム一覧の変化から、知らせるべき出来事を見つける。
///
/// - 自分以外が「強制ここで一句！」を発動した（まだ開催中のもの）
/// - 自分以外から新しいメッセージが届いた
///
/// 新しく参加したルームの、参加する前の出来事は知らせない。
List<AppNotice> detectNotices({
  required List<RoomSummary> before,
  required List<RoomSummary> after,
  required String myUserId,
  required DateTime now,
}) {
  final previous = {for (final summary in before) summary.room.id: summary};
  final notices = <AppNotice>[];
  for (final current in after) {
    final old = previous[current.room.id];
    if (old == null) continue;
    final room = current.room;

    final challenge = current.latestChallenge;
    if (challenge != null &&
        challenge.id != old.latestChallenge?.id &&
        challenge.triggeredBy.id != myUserId &&
        challenge.isActiveAt(now)) {
      notices.add(
        AppNotice(
          kind: NoticeKind.challenge,
          title: '強制ここで一句！',
          body:
              '${challenge.triggeredBy.displayName}さんが「${room.name}」で発動しました。'
              '${_durationLabel(challenge.duration)}以内に一句！',
          location: AppRoutes.challenge(challenge.id),
          tag: 'challenge-${challenge.id}',
        ),
      );
    }

    final message = current.lastMessage;
    if (message != null &&
        message.id != old.lastMessage?.id &&
        message.sender.id != myUserId) {
      notices.add(
        AppNotice(
          kind: NoticeKind.message,
          title: room.name,
          body: '${message.sender.displayName}：${message.body}',
          location: AppRoutes.chat(room.id),
          tag: 'message-${room.id}',
        ),
      );
    }
  }
  return notices;
}

String _durationLabel(Duration duration) => duration.inMinutes >= 1
    ? '${duration.inMinutes}分'
    : '${duration.inSeconds}秒';
