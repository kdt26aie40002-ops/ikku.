import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/storage/key_value_store.dart';
import '../models/app_user.dart';
import '../models/challenge.dart';
import '../models/message.dart';
import '../models/notification_settings.dart';
import '../models/poem.dart';
import '../models/reaction.dart';
import '../models/room.dart';
import 'mock_poem_pool.dart';
import 'mock_snapshot.dart';

/// デモ版の「サーバー」。テーブルと、変更の通知を持つ。
///
/// 本来サーバーで行うチェック（メンバーかどうか・発動制限・締め切りなど）も
/// ここで同じように行い、Supabase に切り替えても画面の動きが変わらないようにする。
///
/// [storage] を渡すとデータをブラウザに保存する。同じブラウザのほかのタブ
/// （ウィンドウ）とはデータを共有し、ログイン中のユーザーだけはタブごとに分ける。
/// これで、ウィンドウを2つ開いて別々のユーザーとして試せる。
class MockStore {
  MockStore({
    required this.challengeDuration,
    this.latency = const Duration(milliseconds: 300),
    this.simulateOthers = true,
    this.storage,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       random = random ?? Random();

  /// 1つのルームで、次に発動できるまでの時間。
  static const cooldown = Duration(hours: 3);

  static const _snapshotKey = 'ikku.demo.snapshot';
  static const _sessionUserKey = 'ikku.demo.userId';
  static const _presenceKey = 'ikku.demo.presence';
  static const _presenceInterval = Duration(seconds: 5);
  static const _presenceTimeout = Duration(seconds: 15);

  final Duration challengeDuration;

  /// 通信にかかる時間の代わりに待つ時間。
  final Duration latency;

  /// ほかのメンバーの投稿やリアクションを自動で起こすか。
  /// ほかのタブでログイン中のユーザーは、本人が操作するので自動では動かさない。
  final bool simulateOthers;
  final KeyValueStore? storage;
  final DateTime Function() _clock;
  final Random random;

  /// サーバー時刻。
  DateTime now() => _clock();

  // ---- テーブル ----

  String? _currentUserId;

  /// このタブでログインしているユーザー。
  String? get currentUserId => _currentUserId;

  set currentUserId(String? userId) {
    _currentUserId = userId;
    storage?.writeSession(_sessionUserKey, userId);
    _beatPresence();
  }

  final users = <String, AppUser>{};

  /// ユーザーID → メールアドレス
  final emails = <String, String>{};
  final rooms = <String, Room>{};
  final memberships = <MockMembership>[];

  /// 招待コード → ルームID
  final invitations = <String, String>{};
  final challenges = <String, MockChallenge>{};
  final poems = <String, MockPoem>{};
  final poemReactions = <MockReaction>{};
  final messages = <String, MockMessage>{};
  final messageReactions = <MockReaction>{};

  /// ユーザーID → 通知設定
  final notificationSettingsByUser = <String, NotificationSettings>{};

  String? get currentEmail =>
      _currentUserId == null ? null : emails[_currentUserId];

  NotificationSettings notificationSettingsOf(String? userId) =>
      notificationSettingsByUser[userId] ?? const NotificationSettings();

  // ---- 変更の通知 ----

  final _changes = StreamController<void>.broadcast();
  final _timers = <Timer>{};
  final _armedChallenges = <String>{};
  var _sequence = 0;

  /// データを変えたら呼ぶ。保存して、画面に知らせる。
  void notify() {
    _persist();
    _emit();
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }

  // ---- 保存と、ほかのタブとの同期 ----

  void Function(MockStore store)? _seed;
  String? _lastSnapshot;
  StreamSubscription<String?>? _storageSubscription;
  Timer? _presenceTimer;

  /// 保存されたデータを読み込む。なければ [seed] で初期データを作って保存する。
  void open({required void Function(MockStore store) seed}) {
    _seed = seed;
    final saved = storage?.read(_snapshotKey);
    if (saved == null || !_load(saved)) {
      seed(this);
      _persist();
    }
    _currentUserId = storage?.readSession(_sessionUserKey);
    _validateSession();
    _armActiveChallenges();
    _storageSubscription = storage?.changes.listen(_onStorageChanged);
    if (storage != null) {
      _beatPresence();
      _presenceTimer = Timer.periodic(_presenceInterval, (_) => _beatPresence());
    }
  }

  /// デモデータを初期状態に戻す（ほかのタブにも反映される）。
  void reset() {
    final seed = _seed;
    if (seed == null) return;
    _cancelTimers();
    users.clear();
    emails.clear();
    rooms.clear();
    memberships.clear();
    invitations.clear();
    challenges.clear();
    poems.clear();
    poemReactions.clear();
    messages.clear();
    messageReactions.clear();
    notificationSettingsByUser.clear();
    seed(this);
    _persist();
    _validateSession();
    _armActiveChallenges();
    _emit();
  }

  void _persist() {
    final storage = this.storage;
    if (storage == null) return;
    final snapshot = jsonEncode(MockSnapshot.encode(this));
    if (snapshot == _lastSnapshot) return;
    try {
      storage.write(_snapshotKey, snapshot);
      _lastSnapshot = snapshot;
    } catch (error) {
      // 容量不足など。画面の操作はそのまま続けられるようにする
      debugPrint('デモデータを保存できませんでした: $error');
    }
  }

  bool _load(String snapshot) {
    try {
      final json = jsonDecode(snapshot);
      if (json is! Map<String, Object?> ||
          !MockSnapshot.decodeInto(this, json)) {
        return false;
      }
      _lastSnapshot = snapshot;
      return true;
    } on FormatException {
      return false;
    }
  }

  /// ほかのタブでデータが変わったら読み込み直す。
  void _onStorageChanged(String? key) {
    if (key != null && key != _snapshotKey) return;
    final snapshot = storage?.read(_snapshotKey);
    if (snapshot == null || snapshot == _lastSnapshot || !_load(snapshot)) {
      return;
    }
    _validateSession();
    _armActiveChallenges();
    _emit();
  }

  /// ログイン中のユーザーが消えていたら（初期化されたなど）ログアウトする。
  void _validateSession() {
    final userId = _currentUserId;
    if (userId != null && !users.containsKey(userId)) currentUserId = null;
  }

  void _armActiveChallenges() {
    final now = this.now();
    for (final challenge in challenges.values.toList()) {
      if (now.isBefore(challenge.endsAt)) startChallengeTimeline(challenge);
    }
  }

  /// このタブでログイン中のユーザーを記録する（ほかのタブから見えるように）。
  void _beatPresence() {
    final storage = this.storage;
    final userId = _currentUserId;
    if (storage == null || userId == null) return;
    final presence = _readPresence()..[userId] = now().millisecondsSinceEpoch;
    try {
      storage.write(_presenceKey, jsonEncode(presence));
    } catch (_) {
      // 記録できなくても、自動の投稿が少し増えるだけ
    }
  }

  Map<String, int> _readPresence() {
    final raw = storage?.read(_presenceKey);
    if (raw == null) return {};
    try {
      return Map<String, num>.from(
        jsonDecode(raw) as Map,
      ).map((userId, at) => MapEntry(userId, at.toInt()));
    } catch (_) {
      return {};
    }
  }

  /// ほかのタブ（ウィンドウ）でこのユーザーがログイン中か。
  bool isActiveElsewhere(String userId) {
    if (storage == null) return false;
    final at = _readPresence()[userId];
    return at != null &&
        now().difference(DateTime.fromMillisecondsSinceEpoch(at)) <
            _presenceTimeout;
  }

  /// [query] の結果を流し、データが変わるたびに流し直す（Realtime の代わり）。
  Stream<T> watch<T>(T Function() query) {
    late final StreamController<T> controller;
    StreamSubscription<void>? subscription;
    void emit() {
      if (controller.isClosed) return;
      try {
        controller.add(query());
      } catch (error, stackTrace) {
        controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<T>(
      onListen: () {
        emit();
        subscription = _changes.stream.listen((_) => emit());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  Future<void> simulateLatency() => latency == Duration.zero
      ? Future<void>.value()
      : Future<void>.delayed(latency);

  /// [at] になったら [action] を実行し、変更を通知する。
  void schedule(DateTime at, void Function() action) {
    late final Timer timer;
    final delay = at.difference(now());
    timer = Timer(delay.isNegative ? Duration.zero : delay, () {
      _timers.remove(timer);
      action();
      notify();
    });
    _timers.add(timer);
  }

  /// ほかのタブと重ならないよう、乱数も混ぜる。
  String newId(String prefix) =>
      '$prefix-${now().microsecondsSinceEpoch}-${_sequence++}'
      '${random.nextInt(0x7fffffff).toRadixString(36)}';

  // 見間違えやすい文字（0/O、1/I）は使わない
  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String newInviteCode() {
    while (true) {
      final code = String.fromCharCodes([
        for (var i = 0; i < 8; i++)
          _codeAlphabet.codeUnitAt(random.nextInt(_codeAlphabet.length)),
      ]);
      if (!invitations.containsKey(code)) return code;
    }
  }

  void _cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _armedChallenges.clear();
  }

  void dispose() {
    _cancelTimers();
    _presenceTimer?.cancel();
    _storageSubscription?.cancel();
    _changes.close();
  }

  // ---- よく使う問い合わせ ----

  AppUser? get currentUser =>
      currentUserId == null ? null : users[currentUserId];

  String requireUserId() {
    final userId = currentUserId;
    if (userId == null) throw const AppException('ログインしてください');
    return userId;
  }

  MockMembership? membershipOf(String roomId, String? userId) => memberships
      .where((m) => m.roomId == roomId && m.userId == userId)
      .firstOrNull;

  bool isMember(String roomId, String? userId) =>
      membershipOf(roomId, userId) != null;

  /// ログイン中のユーザーがメンバーでなければ例外にする（サーバーの RLS に相当）。
  String requireMember(String roomId) {
    final userId = requireUserId();
    if (!isMember(roomId, userId)) {
      throw const AppException('このルームのメンバーではありません');
    }
    return userId;
  }

  /// 参加が早い順。
  List<MockMembership> membersOf(String roomId) =>
      memberships.where((m) => m.roomId == roomId).toList()
        ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt));

  MockChallenge? latestChallengeOf(String roomId) {
    MockChallenge? latest;
    for (final challenge in challenges.values) {
      if (challenge.roomId != roomId) continue;
      if (latest == null || challenge.startedAt.isAfter(latest.startedAt)) {
        latest = challenge;
      }
    }
    return latest;
  }

  /// 投稿順。
  List<MockPoem> poemsOf(String challengeId) =>
      poems.values.where((p) => p.challengeId == challengeId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  bool hasSubmitted(String challengeId, String userId) => poems.values.any(
    (p) => p.challengeId == challengeId && p.authorId == userId,
  );

  /// ルームと、そのルームのデータをすべて消す。
  void deleteRoomData(String roomId) {
    rooms.remove(roomId);
    memberships.removeWhere((m) => m.roomId == roomId);
    invitations.removeWhere((_, id) => id == roomId);

    final challengeIds = {
      for (final c in challenges.values)
        if (c.roomId == roomId) c.id,
    };
    challenges.removeWhere((id, _) => challengeIds.contains(id));
    final poemIds = {
      for (final p in poems.values)
        if (challengeIds.contains(p.challengeId)) p.id,
    };
    poems.removeWhere((id, _) => poemIds.contains(id));
    poemReactions.removeWhere((r) => poemIds.contains(r.targetId));

    final messageIds = {
      for (final m in messages.values)
        if (m.roomId == roomId) m.id,
    };
    messages.removeWhere((id, _) => messageIds.contains(id));
    messageReactions.removeWhere((r) => messageIds.contains(r.targetId));
  }

  // ---- 行 → モデル ----

  Challenge toChallenge(MockChallenge row) => Challenge(
    id: row.id,
    roomId: row.roomId,
    triggeredBy: users[row.triggeredById]!,
    startedAt: row.startedAt,
    endsAt: row.endsAt,
    nextAvailableAt: row.nextAvailableAt,
  );

  Poem toPoem(MockPoem row) => Poem(
    id: row.id,
    challengeId: row.challengeId,
    author: users[row.authorId]!,
    lines: row.lines,
    createdAt: row.createdAt,
    reactions: _summaryOf(poemReactions, row.id),
  );

  Message toMessage(MockMessage row) {
    final reply = row.replyToId == null ? null : messages[row.replyToId];
    return Message(
      id: row.id,
      roomId: row.roomId,
      sender: users[row.senderId]!,
      body: row.body,
      createdAt: row.createdAt,
      replyTo: reply == null
          ? null
          : MessageReplyPreview(
              messageId: reply.id,
              senderName: users[reply.senderId]!.displayName,
              body: reply.body,
            ),
      reactions: _summaryOf(messageReactions, row.id),
    );
  }

  ReactionSummary _summaryOf(Set<MockReaction> reactions, String targetId) {
    return ReactionSummary.fromEntries(
      [
        for (final r in reactions)
          if (r.targetId == targetId) (r.userId, r.kind),
      ],
      myUserId: currentUserId,
    );
  }

  // ---- ほかのメンバーの動き ----

  /// イベントが始まったら呼ぶ。締め切りの瞬間に一斉公開を知らせ、
  /// ほかのメンバーの投稿とリアクションを起こす。
  void startChallengeTimeline(MockChallenge challenge) {
    // 同じイベントの予定を二重に立てない（読み込み直したときなど）
    if (!_armedChallenges.add(challenge.id)) return;
    // 締め切りで川柳が見えるようになるので、そのタイミングで一覧を更新する
    schedule(challenge.endsAt, () {});
    if (!simulateOthers) return;

    final remaining = challenge.endsAt.difference(now());
    if (remaining <= Duration.zero) return;
    for (final member in membersOf(challenge.roomId)) {
      final userId = member.userId;
      if (!_isSimulated(userId) || hasSubmitted(challenge.id, userId)) {
        continue;
      }
      // 全員が投稿するとは限らない
      if (random.nextDouble() < 0.2) continue;
      final postAt = now().add(remaining * (0.1 + random.nextDouble() * 0.75));
      schedule(postAt, () {
        final stillOpen =
            challenges.containsKey(challenge.id) &&
            isMember(challenge.roomId, userId) &&
            _isSimulated(userId) &&
            !hasSubmitted(challenge.id, userId) &&
            now().isBefore(challenge.endsAt);
        if (!stillOpen) return;
        final id = newId('poem');
        poems[id] = MockPoem(
          id: id,
          challengeId: challenge.id,
          authorId: userId,
          lines: MockPoemPool.pick(random),
          createdAt: now(),
        );
      });
    }

    // 公開されたら、ほかのメンバーがリアクションする
    schedule(challenge.endsAt.add(const Duration(seconds: 4)), () {
      for (final poem in poemsOf(challenge.id)) {
        for (final member in membersOf(challenge.roomId)) {
          if (!_isSimulated(member.userId) || member.userId == poem.authorId) {
            continue;
          }
          if (random.nextDouble() < 0.5) {
            poemReactions.add((
              targetId: poem.id,
              userId: member.userId,
              kind: ReactionKind.values[random.nextInt(ReactionKind.values.length)],
            ));
          }
        }
      }
    });
  }

  /// 自動で動かすメンバーか（このタブ・ほかのタブでログイン中の人は本人が操作する）。
  bool _isSimulated(String userId) =>
      userId != currentUserId && !isActiveElsewhere(userId);
}

class MockMembership {
  MockMembership({
    required this.roomId,
    required this.userId,
    required this.role,
    required this.joinedAt,
    required this.lastReadAt,
  });

  final String roomId;
  final String userId;
  RoomRole role;
  final DateTime joinedAt;

  /// ここまでのメッセージを読んだ。
  DateTime lastReadAt;
}

class MockChallenge {
  /// [nextAvailableAt] を省くと、発動から [MockStore.cooldown] 後になる。
  MockChallenge({
    required this.id,
    required this.roomId,
    required this.triggeredById,
    required this.startedAt,
    required this.endsAt,
    DateTime? nextAvailableAt,
  }) : nextAvailableAt = nextAvailableAt ?? startedAt.add(MockStore.cooldown);

  final String id;
  final String roomId;
  final String triggeredById;
  final DateTime startedAt;
  final DateTime endsAt;

  /// このルームで次に発動できる時刻（サーバーの next_available_at に相当）。
  final DateTime nextAvailableAt;

  MockChallenge withNextAvailableAt(DateTime time) => MockChallenge(
    id: id,
    roomId: roomId,
    triggeredById: triggeredById,
    startedAt: startedAt,
    endsAt: endsAt,
    nextAvailableAt: time,
  );
}

class MockPoem {
  const MockPoem({
    required this.id,
    required this.challengeId,
    required this.authorId,
    required this.lines,
    required this.createdAt,
  });

  final String id;
  final String challengeId;
  final String authorId;
  final List<String> lines;
  final DateTime createdAt;
}

class MockMessage {
  const MockMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.replyToId,
  });

  final String id;
  final String roomId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? replyToId;
}

/// 1人が同じ対象に同じ種類を付けられるのは1回だけ（Set で重複を防ぐ）。
typedef MockReaction = ({String targetId, String userId, ReactionKind kind});
