import '../../core/errors/app_exception.dart';
import '../models/challenge.dart';
import '../models/poem.dart';
import '../models/reaction.dart';
import '../repositories/challenge_repository.dart';
import 'mock_store.dart';

class MockChallengeRepository implements ChallengeRepository {
  MockChallengeRepository(this._store);

  final MockStore _store;

  @override
  Stream<Challenge?> watchLatestChallenge(String roomId) => _store.watch(() {
    if (!_store.isMember(roomId, _store.currentUserId)) return null;
    final latest = _store.latestChallengeOf(roomId);
    return latest == null ? null : _store.toChallenge(latest);
  });

  @override
  Stream<List<ChallengeFeedItem>> watchRoomFeed(String roomId) =>
      _store.watch(() {
        if (!_store.isMember(roomId, _store.currentUserId)) {
          return const <ChallengeFeedItem>[];
        }
        final now = _store.now();
        final ended =
            _store.challenges.values
                .where((c) => c.roomId == roomId && !now.isBefore(c.endsAt))
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return [
          for (final challenge in ended)
            ChallengeFeedItem(
              challenge: _store.toChallenge(challenge),
              poems: [
                for (final poem in _store.poemsOf(challenge.id))
                  _store.toPoem(poem),
              ],
            ),
        ];
      });

  @override
  Stream<Challenge?> watchChallenge(String challengeId) => _store.watch(() {
    final row = _store.challenges[challengeId];
    if (row == null || !_store.isMember(row.roomId, _store.currentUserId)) {
      return null;
    }
    return _store.toChallenge(row);
  });

  @override
  Stream<List<Submission>> watchSubmissions(String challengeId) =>
      _store.watch(() {
        final row = _store.challenges[challengeId];
        if (row == null || !_store.isMember(row.roomId, _store.currentUserId)) {
          return const <Submission>[];
        }
        return [
          for (final poem in _store.poemsOf(challengeId))
            Submission(userId: poem.authorId, submittedAt: poem.createdAt),
        ];
      });

  @override
  Stream<List<Poem>> watchPoems(String challengeId) => _store.watch(() {
    final row = _store.challenges[challengeId];
    final userId = _store.currentUserId;
    if (row == null || !_store.isMember(row.roomId, userId)) {
      return const <Poem>[];
    }
    // 締め切りまでは自分の句しか見えない（サーバーの RLS でも同じ制限をかける）
    final revealed = !_store.now().isBefore(row.endsAt);
    return [
      for (final poem in _store.poemsOf(challengeId))
        if (revealed || poem.authorId == userId) _store.toPoem(poem),
    ];
  });

  @override
  Future<Challenge> trigger(String roomId) async {
    await _store.simulateLatency();
    final userId = _store.requireMember(roomId);
    final now = _store.now();
    // 同時に押されても、先に処理された1人だけが通る（後の人はここで弾かれる）
    final latest = _store.latestChallengeOf(roomId);
    if (latest != null && now.isBefore(latest.nextAvailableAt)) {
      throw ChallengeCooldownException(latest.nextAvailableAt);
    }
    final challenge = MockChallenge(
      id: _store.newId('challenge'),
      roomId: roomId,
      triggeredById: userId,
      startedAt: now,
      endsAt: now.add(_store.challengeDuration),
    );
    _store.challenges[challenge.id] = challenge;
    _store.startChallengeTimeline(challenge);
    _store.notify();
    return _store.toChallenge(challenge);
  }

  @override
  Future<int> resetCooldowns() async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    final now = _store.now();
    var count = 0;
    for (final row in _store.challenges.values.toList()) {
      if (!_store.isMember(row.roomId, userId)) continue;
      // 開催中なら締め切り、終わっていればいまから発動できるようにする
      final availableAt = now.isBefore(row.endsAt) ? row.endsAt : now;
      if (!row.nextAvailableAt.isAfter(availableAt)) continue;
      _store.challenges[row.id] = row.withNextAvailableAt(availableAt);
      count++;
    }
    if (count > 0) _store.notify();
    return count;
  }

  @override
  Future<void> submitPoem({
    required String challengeId,
    required List<String> lines,
  }) async {
    await _store.simulateLatency();
    final challenge = _store.challenges[challengeId];
    if (challenge == null) throw const AppException('イベントが見つかりません');
    final userId = _store.requireMember(challenge.roomId);
    if (!_store.now().isBefore(challenge.endsAt)) {
      throw const AppException('時間切れです。次の一句をお楽しみに！');
    }
    if (_store.hasSubmitted(challengeId, userId)) {
      throw const AppException('この回はもう投稿済みです');
    }
    final error = Poem.validate(lines);
    if (error != null) throw AppException(error);

    final id = _store.newId('poem');
    _store.poems[id] = MockPoem(
      id: id,
      challengeId: challengeId,
      authorId: userId,
      lines: [for (final line in lines) line.trim()],
      createdAt: _store.now(),
    );
    _store.notify();
  }

  @override
  Future<void> togglePoemReaction({
    required String poemId,
    required ReactionKind kind,
  }) async {
    final poem = _store.poems[poemId];
    if (poem == null) throw const AppException('一句が見つかりません');
    final challenge = _store.challenges[poem.challengeId]!;
    final userId = _store.requireMember(challenge.roomId);
    final revealed = !_store.now().isBefore(challenge.endsAt);
    if (!revealed && poem.authorId != userId) {
      throw const AppException('まだ公開されていません');
    }
    final reaction = (targetId: poemId, userId: userId, kind: kind);
    if (!_store.poemReactions.remove(reaction)) {
      _store.poemReactions.add(reaction);
    }
    _store.notify();
  }
}
