import '../models/app_user.dart';
import '../models/challenge.dart';
import '../models/message.dart';
import '../models/notification_settings.dart';
import '../models/poem.dart';
import '../models/reaction.dart';
import '../models/room.dart';

/// サーバーから届いた JSON を、アプリのモデルに変える。
typedef Json = Map<String, dynamic>;

DateTime _time(Object? value) => DateTime.parse(value! as String);

/// 退出・削除されたユーザーは名前を出せないので、代わりの表示にする。
AppUser userFromJson(Object? json) {
  if (json is! Map) return const AppUser(id: '', displayName: '退出したメンバー');
  return AppUser(
    id: json['id'] as String,
    displayName: (json['display_name'] as String?) ?? '',
    avatarUrl: json['avatar_url'] as String?,
  );
}

NotificationSettings notificationSettingsFromJson(Json json) => NotificationSettings(
  challenge: json['notify_challenge'] as bool? ?? true,
  messages: json['notify_messages'] as bool? ?? true,
);

Room roomFromJson(Json json) => Room(
  id: json['id'] as String,
  name: json['name'] as String,
  iconUrl: json['icon_url'] as String?,
  ownerId: json['owner_id'] as String,
  createdAt: _time(json['created_at']),
);

RoomMember memberFromJson(Json json) => RoomMember(
  user: userFromJson(json['user']),
  role: RoomRole.values.byName(json['role'] as String),
  joinedAt: _time(json['joined_at']),
);

Challenge challengeFromJson(Json json) => Challenge(
  id: json['id'] as String,
  roomId: json['room_id'] as String,
  triggeredBy: userFromJson(json['triggered_by']),
  startedAt: _time(json['started_at']),
  endsAt: _time(json['ends_at']),
  nextAvailableAt: _time(json['next_available_at']),
);

ReactionSummary reactionsFromJson(Object? json, String? myUserId) {
  final entries = <(String, ReactionKind)>[];
  for (final item in (json as List?) ?? const []) {
    final kind = ReactionKind.values.asNameMap()[(item as Map)['kind']];
    if (kind != null) entries.add((item['user_id'] as String, kind));
  }
  return ReactionSummary.fromEntries(entries, myUserId: myUserId);
}

Poem poemFromJson(Json json, String? myUserId) => Poem(
  id: json['id'] as String,
  challengeId: json['challenge_id'] as String,
  author: userFromJson(json['author']),
  lines: [for (final line in json['lines'] as List) line as String],
  createdAt: _time(json['created_at']),
  reactions: reactionsFromJson(json['reactions'], myUserId),
);

Message messageFromJson(Json json, String? myUserId) {
  final reply = json['reply_to'];
  return Message(
    id: json['id'] as String,
    roomId: json['room_id'] as String,
    sender: userFromJson(json['sender']),
    body: json['body'] as String,
    createdAt: _time(json['created_at']),
    replyTo: reply is Map
        ? MessageReplyPreview(
            messageId: reply['id'] as String,
            senderName: (reply['sender_name'] as String?) ?? '退出したメンバー',
            body: reply['body'] as String,
          )
        : null,
    reactions: reactionsFromJson(json['reactions'], myUserId),
  );
}

RoomSummary summaryFromJson(Json json) {
  final room = roomFromJson(json['room'] as Json);
  final challenge = json['latest_challenge'];
  final message = json['last_message'];
  return RoomSummary(
    room: room,
    memberCount: (json['member_count'] as num).toInt(),
    unreadCount: (json['unread_count'] as num).toInt(),
    latestChallenge: challenge is Map ? challengeFromJson(Json.from(challenge)) : null,
    lastMessage: message is Map
        ? messageFromJson({...Json.from(message), 'reactions': const []}, null)
        : null,
  );
}
