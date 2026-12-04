import 'dart:math';

import '../models/app_user.dart';
import '../models/reaction.dart';
import '../models/room.dart';
import 'mock_store.dart';

/// デモデータの初期状態。画面遷移や操作感を確かめられるよう、状態の違うルームを用意する。
/// （「ゆう」から見た状態）
///
/// - ゼミの民: 25分前に発動済み → 発動制限中（あと35分）
/// - 高校の同期: いま「強制ここで一句！」の最中
/// - バイト終わり組: まだ一度も発動していない → すぐ発動できる
/// - サークルの残党: 自分は未参加。招待コード DEMO-5757 で参加できる
abstract final class MockSeed {
  static const meId = 'user-me';
  static const demoInviteCode = 'DEMO5757';

  static const _haruka = 'user-haruka';
  static const _sota = 'user-sota';
  static const _mio = 'user-mio';
  static const _kento = 'user-kento';
  static const _rin = 'user-rin';

  /// ログイン画面に並べるデモユーザー。
  static const demoUserIds = [meId, _haruka, _sota, _mio, _kento, _rin];

  static void populate(MockStore store) {
    final now = store.now();
    DateTime ago(Duration duration) => now.subtract(duration);
    // 毎回同じ見た目になるよう、リアクションの付け方は固定の乱数で決める
    final seeded = Random(575);

    void addUser(String id, String name, String email) {
      store.users[id] = AppUser(id: id, displayName: name);
      store.emails[id] = email;
    }

    addUser(meId, 'ゆう', 'you@example.com');
    addUser(_haruka, 'はるか', 'haruka@example.com');
    addUser(_sota, 'そうた', 'sota@example.com');
    addUser(_mio, 'みお', 'mio@example.com');
    addUser(_kento, 'けんと', 'kento@example.com');
    addUser(_rin, 'りん', 'rin@example.com');

    void addRoom(
      String id,
      String name, {
      required String ownerId,
      required List<String> memberIds,
      required Duration age,
      required String inviteCode,
      Duration lastReadAgo = Duration.zero,
    }) {
      store.rooms[id] = Room(
        id: id,
        name: name,
        ownerId: ownerId,
        createdAt: ago(age),
      );
      for (final (index, userId) in memberIds.indexed) {
        store.memberships.add(
          MockMembership(
            roomId: id,
            userId: userId,
            role: userId == ownerId ? RoomRole.owner : RoomRole.member,
            joinedAt: ago(age).add(Duration(minutes: index)),
            lastReadAt: userId == meId ? ago(lastReadAgo) : now,
          ),
        );
      }
      store.invitations[inviteCode] = id;
    }

    MockChallenge addChallenge(
      String id,
      String roomId, {
      required String by,
      required DateTime startedAt,
      required Map<String, List<String>> poems,
    }) {
      final challenge = MockChallenge(
        id: id,
        roomId: roomId,
        triggeredById: by,
        startedAt: startedAt,
        endsAt: startedAt.add(store.challengeDuration),
      );
      store.challenges[id] = challenge;
      final revealed = !now.isBefore(challenge.endsAt);
      final memberIds = [for (final m in store.membersOf(roomId)) m.userId];
      var order = 1;
      for (final MapEntry(key: authorId, value: lines) in poems.entries) {
        final poemId = '$id-$authorId';
        final postedAt = startedAt.add(Duration(seconds: 35 * order++));
        store.poems[poemId] = MockPoem(
          id: poemId,
          challengeId: id,
          authorId: authorId,
          lines: lines,
          createdAt: postedAt.isAfter(now) ? now : postedAt,
        );
        if (!revealed) continue;
        for (final reactorId in memberIds) {
          if (reactorId == authorId || seeded.nextDouble() < 0.45) continue;
          store.poemReactions.add((
            targetId: poemId,
            userId: reactorId,
            kind: ReactionKind.values[seeded.nextInt(ReactionKind.values.length)],
          ));
        }
      }
      return challenge;
    }

    void addMessages(
      String roomId,
      List<(String id, String by, Duration ago, String body, String? replyTo)>
      rows,
    ) {
      for (final (id, by, age, body, replyTo) in rows) {
        store.messages[id] = MockMessage(
          id: id,
          roomId: roomId,
          senderId: by,
          body: body,
          createdAt: ago(age),
          replyToId: replyTo,
        );
      }
    }

    // ---- ゼミの民（自分がオーナー。発動制限中） ----
    addRoom(
      'room-zemi',
      'ゼミの民',
      ownerId: meId,
      memberIds: [meId, _haruka, _sota, _mio],
      age: const Duration(days: 30),
      inviteCode: 'K7Q2M9XP',
      lastReadAgo: const Duration(minutes: 20),
    );
    addChallenge(
      'challenge-zemi-1',
      'room-zemi',
      by: _haruka,
      startedAt: ago(const Duration(days: 1, hours: 2)),
      poems: {
        _haruka: ['ゼミ発表', 'スライドだけは', 'やる気ある'],
        meId: ['課題やる', 'その前にまず', '部屋掃除'],
        _sota: ['目覚ましを', '止めた記憶が', 'ございません'],
        _mio: ['コンビニの', '新作スイーツ', '全部買う'],
      },
    );
    addChallenge(
      'challenge-zemi-2',
      'room-zemi',
      by: _sota,
      startedAt: ago(const Duration(minutes: 25)),
      poems: {
        _sota: ['既読つけ', '三日寝かせて', '「それな」だけ'],
        _haruka: ['寝る前の', '「ちょっとだけ」が', '朝になる'],
        meId: ['予定なし', 'なのに休日', '一瞬だ'],
      },
    );
    addMessages('room-zemi', [
      ('msg-z1', _haruka, const Duration(days: 2, hours: 3), '来週のゼミ、発表順どうする？', null),
      ('msg-z2', _sota, const Duration(days: 2, hours: 2, minutes: 50), 'じゃんけんで決めよう', null),
      ('msg-z3', _mio, const Duration(days: 2, hours: 2, minutes: 48), 'それ毎回そうたが負けるやつ', 'msg-z2'),
      ('msg-z4', _sota, const Duration(days: 1, hours: 1, minutes: 40), 'さっきの一句、はるかの天才すぎる', null),
      ('msg-z5', _haruka, const Duration(days: 1, hours: 1, minutes: 38), 'でしょ', null),
      ('msg-z6', meId, const Duration(minutes: 42), '今日の課題おわった人いる？', null),
      ('msg-z7', _mio, const Duration(minutes: 40), 'まだ0文字', 'msg-z6'),
      ('msg-z8', _sota, const Duration(minutes: 31), '一句で現実逃避しよ', null),
      ('msg-z9', _haruka, const Duration(minutes: 14), 'そうたの句、わかりすぎてつらい', null),
      ('msg-z10', _mio, const Duration(minutes: 10), 'わかる', 'msg-z9'),
    ]);
    store.messageReactions.addAll([
      (targetId: 'msg-z4', userId: meId, kind: ReactionKind.fire),
      (targetId: 'msg-z4', userId: _mio, kind: ReactionKind.fire),
      (targetId: 'msg-z7', userId: meId, kind: ReactionKind.skull),
      (targetId: 'msg-z7', userId: _haruka, kind: ReactionKind.laugh),
    ]);

    // ---- 高校の同期（いまイベント中） ----
    addRoom(
      'room-koko',
      '高校の同期',
      ownerId: _kento,
      memberIds: [_kento, meId, _rin, _haruka, _sota],
      age: const Duration(days: 60),
      inviteCode: 'H4TR8WNC',
      lastReadAgo: const Duration(hours: 3),
    );
    addChallenge(
      'challenge-koko-1',
      'room-koko',
      by: _rin,
      startedAt: ago(const Duration(days: 3)),
      poems: {
        _kento: ['エレベーター', '閉じるボタンを', '連打する'],
        _rin: ['グループの', '通知を切って', '置いてかれ'],
        _haruka: ['傘忘れ', '天気予報を', '恨む午後'],
      },
    );
    final activeChallenge = addChallenge(
      'challenge-koko-live',
      'room-koko',
      by: _kento,
      startedAt: ago(_elapsedOfLiveChallenge(store.challengeDuration)),
      poems: {
        _kento: ['冷蔵庫', '開けて閉めてを', '三回目'],
        _rin: ['推しの顔', '見てたらもう', '午前二時'],
      },
    );
    addMessages('room-koko', [
      ('msg-k1', _kento, const Duration(days: 3, hours: 2), '同窓会の日程そろそろ決めよ', null),
      ('msg-k2', _rin, const Duration(days: 3, hours: 1), '12月の第2土曜どう？', 'msg-k1'),
      ('msg-k3', _haruka, const Duration(hours: 5), 'いいね', null),
      ('msg-k4', _sota, const Duration(hours: 4), '参加で！', null),
      ('msg-k5', _kento, const Duration(hours: 2), '店予約しとくわ', null),
      ('msg-k6', _rin, const Duration(hours: 1), 'ありがと〜', null),
    ]);

    // ---- バイト終わり組（まだ発動していない） ----
    addRoom(
      'room-baito',
      'バイト終わり組',
      ownerId: _mio,
      memberIds: [_mio, meId, _rin],
      age: const Duration(days: 7),
      inviteCode: 'B6YD3JFA',
    );
    addMessages('room-baito', [
      ('msg-b1', _mio, const Duration(days: 1), 'おつかれ〜', null),
      ('msg-b2', _rin, const Duration(hours: 23), '今日まじで忙しかった', null),
      ('msg-b3', meId, const Duration(hours: 22, minutes: 58), 'ほんとそれ', 'msg-b2'),
    ]);

    // ---- サークルの残党（自分は未参加。招待コードで参加できる） ----
    addRoom(
      'room-circle',
      'サークルの残党',
      ownerId: _haruka,
      memberIds: [_haruka, _kento, _rin],
      age: const Duration(days: 90),
      inviteCode: demoInviteCode,
    );
    addChallenge(
      'challenge-circle-1',
      'room-circle',
      by: _kento,
      startedAt: ago(const Duration(days: 2)),
      poems: {
        _haruka: ['テスト前', '急に始まる', '断捨離'],
        _kento: ['ダイエット', '明日からって', '何度目だ'],
      },
    );
    addMessages('room-circle', [
      ('msg-c1', _kento, const Duration(days: 2), '久しぶりに集まりたいね', null),
    ]);

    store.startChallengeTimeline(activeChallenge);
  }

  /// 開催中のイベントは、制限時間の2割ほど経った状態にする。
  static Duration _elapsedOfLiveChallenge(Duration challengeDuration) {
    final elapsed = challengeDuration * 0.2;
    return elapsed > const Duration(minutes: 2)
        ? const Duration(minutes: 2)
        : elapsed;
  }
}
