import '../models/app_user.dart';
import '../models/notification_settings.dart';
import '../models/reaction.dart';
import '../models/room.dart';
import 'mock_store.dart';

/// デモデータを JSON にして保存する／読み込む。
abstract final class MockSnapshot {
  /// 保存形式を変えたら上げる（古い形式のデータは読み込まずに初期データに戻す）。
  static const schema = 1;

  static Map<String, Object?> encode(MockStore store) => {
    'schema': schema,
    'users': [
      for (final user in store.users.values)
        {'id': user.id, 'name': user.displayName, 'avatar': user.avatarUrl},
    ],
    'emails': store.emails,
    'rooms': [
      for (final room in store.rooms.values)
        {
          'id': room.id,
          'name': room.name,
          'icon': room.iconUrl,
          'owner': room.ownerId,
          'createdAt': _time(room.createdAt),
        },
    ],
    'memberships': [
      for (final m in store.memberships)
        {
          'room': m.roomId,
          'user': m.userId,
          'role': m.role.name,
          'joinedAt': _time(m.joinedAt),
          'lastReadAt': _time(m.lastReadAt),
        },
    ],
    'invitations': store.invitations,
    'challenges': [
      for (final c in store.challenges.values)
        {
          'id': c.id,
          'room': c.roomId,
          'by': c.triggeredById,
          'startedAt': _time(c.startedAt),
          'endsAt': _time(c.endsAt),
          'nextAvailableAt': _time(c.nextAvailableAt),
        },
    ],
    'poems': [
      for (final p in store.poems.values)
        {
          'id': p.id,
          'challenge': p.challengeId,
          'author': p.authorId,
          'lines': p.lines,
          'createdAt': _time(p.createdAt),
        },
    ],
    'poemReactions': [for (final r in store.poemReactions) _reaction(r)],
    'messages': [
      for (final m in store.messages.values)
        {
          'id': m.id,
          'room': m.roomId,
          'sender': m.senderId,
          'body': m.body,
          'createdAt': _time(m.createdAt),
          'replyTo': m.replyToId,
        },
    ],
    'messageReactions': [for (final r in store.messageReactions) _reaction(r)],
    'notificationSettings': {
      for (final MapEntry(key: userId, value: settings)
          in store.notificationSettingsByUser.entries)
        userId: {'challenge': settings.challenge, 'messages': settings.messages},
    },
  };

  /// [json] の内容で [store] のデータを置き換える。形式が合わなければ何も変えずに false。
  static bool decodeInto(MockStore store, Map<String, Object?> json) {
    if (json['schema'] != schema) return false;
    try {
      final users = [
        for (final u in _list(json['users']))
          AppUser(
            id: u['id'] as String,
            displayName: u['name'] as String,
            avatarUrl: u['avatar'] as String?,
          ),
      ];
      final emails = Map<String, String>.from(json['emails'] as Map);
      final rooms = [
        for (final r in _list(json['rooms']))
          Room(
            id: r['id'] as String,
            name: r['name'] as String,
            iconUrl: r['icon'] as String?,
            ownerId: r['owner'] as String,
            createdAt: _date(r['createdAt']),
          ),
      ];
      final memberships = [
        for (final m in _list(json['memberships']))
          MockMembership(
            roomId: m['room'] as String,
            userId: m['user'] as String,
            role: RoomRole.values.byName(m['role'] as String),
            joinedAt: _date(m['joinedAt']),
            lastReadAt: _date(m['lastReadAt']),
          ),
      ];
      final invitations = Map<String, String>.from(json['invitations'] as Map);
      final challenges = [
        for (final c in _list(json['challenges']))
          MockChallenge(
            id: c['id'] as String,
            roomId: c['room'] as String,
            triggeredById: c['by'] as String,
            startedAt: _date(c['startedAt']),
            endsAt: _date(c['endsAt']),
            // 待ち時間のリセットより前に保存されたデータにはないので、発動時刻から決める
            nextAvailableAt: c['nextAvailableAt'] == null
                ? null
                : _date(c['nextAvailableAt']),
          ),
      ];
      final poems = [
        for (final p in _list(json['poems']))
          MockPoem(
            id: p['id'] as String,
            challengeId: p['challenge'] as String,
            authorId: p['author'] as String,
            lines: List<String>.from(p['lines'] as List),
            createdAt: _date(p['createdAt']),
          ),
      ];
      final poemReactions = _list(json['poemReactions']).map(_readReaction).toSet();
      final messages = [
        for (final m in _list(json['messages']))
          MockMessage(
            id: m['id'] as String,
            roomId: m['room'] as String,
            senderId: m['sender'] as String,
            body: m['body'] as String,
            createdAt: _date(m['createdAt']),
            replyToId: m['replyTo'] as String?,
          ),
      ];
      final messageReactions = _list(
        json['messageReactions'],
      ).map(_readReaction).toSet();
      final settings = {
        for (final MapEntry(key: userId, value: value)
            in (json['notificationSettings'] as Map).entries)
          userId as String: NotificationSettings(
            challenge: (value as Map)['challenge'] as bool,
            messages: value['messages'] as bool,
          ),
      };

      // すべて読めたときだけ置き換える
      store.users
        ..clear()
        ..addAll({for (final user in users) user.id: user});
      store.emails
        ..clear()
        ..addAll(emails);
      store.rooms
        ..clear()
        ..addAll({for (final room in rooms) room.id: room});
      store.memberships
        ..clear()
        ..addAll(memberships);
      store.invitations
        ..clear()
        ..addAll(invitations);
      store.challenges
        ..clear()
        ..addAll({for (final c in challenges) c.id: c});
      store.poems
        ..clear()
        ..addAll({for (final p in poems) p.id: p});
      store.poemReactions
        ..clear()
        ..addAll(poemReactions);
      store.messages
        ..clear()
        ..addAll({for (final m in messages) m.id: m});
      store.messageReactions
        ..clear()
        ..addAll(messageReactions);
      store.notificationSettingsByUser
        ..clear()
        ..addAll(settings);
      return true;
    } catch (_) {
      // 壊れたデータ・古い形式のデータ
      return false;
    }
  }

  static int _time(DateTime time) => time.millisecondsSinceEpoch;

  static DateTime _date(Object? value) =>
      DateTime.fromMillisecondsSinceEpoch((value as num).toInt());

  static List<Map<String, Object?>> _list(Object? value) => [
    for (final item in value as List) Map<String, Object?>.from(item as Map),
  ];

  static Map<String, Object?> _reaction(MockReaction reaction) => {
    'target': reaction.targetId,
    'user': reaction.userId,
    'kind': reaction.kind.name,
  };

  static MockReaction _readReaction(Map<String, Object?> json) => (
    targetId: json['target'] as String,
    userId: json['user'] as String,
    kind: ReactionKind.values.byName(json['kind'] as String),
  );
}
