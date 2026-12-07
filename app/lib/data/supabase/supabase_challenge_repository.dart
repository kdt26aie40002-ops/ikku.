import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/server_clock.dart';
import '../models/challenge.dart';
import '../models/poem.dart';
import '../models/reaction.dart';
import '../repositories/challenge_repository.dart';
import 'supabase_mappers.dart';
import 'supabase_support.dart';

class SupabaseChallengeRepository implements ChallengeRepository {
  SupabaseChallengeRepository(this._client, this._clock);

  final SupabaseClient _client;
  final ServerClock _clock;

  String? get _myId => _client.auth.currentUser?.id;

  /// まだ締め切り前なら、その時刻（そこで見え方が変わるので読み込み直す）。
  DateTime? _upcoming(DateTime? endsAt) =>
      endsAt != null && _clock.now().isBefore(endsAt) ? endsAt : null;

  Future<Challenge?> _challenge(String rpc, Map<String, dynamic> params) async {
    final row = await _client.rpc<dynamic>(rpc, params: params);
    return row is Map ? challengeFromJson(Json.from(row)) : null;
  }

  @override
  Stream<Challenge?> watchLatestChallenge(String roomId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'challenges': eqFilter('room_id', roomId)},
    fetch: () => _challenge('latest_challenge', {'p_room': roomId}),
  );

  @override
  Stream<List<ChallengeFeedItem>> watchRoomFeed(String roomId) => liveQuery(
    _client,
    clock: _clock,
    tables: {
      'challenges': eqFilter('room_id', roomId),
      'poems': null,
      'reactions': null,
    },
    fetch: () async {
      final rows = await _client.rpc<List<dynamic>>('room_feed', params: {'p_room': roomId});
      final latest = await _challenge('latest_challenge', {'p_room': roomId});
      final items = [
        for (final row in rows)
          ChallengeFeedItem(
            challenge: challengeFromJson(Json.from((row as Map)['challenge'] as Map)),
            poems: [
              for (final poem in row['poems'] as List)
                poemFromJson(Json.from(poem as Map), _myId),
            ],
          ),
      ];
      return (items: items, nextEnd: _upcoming(latest?.endsAt));
    },
    // 開催中のイベントが終わったら、タイムラインに出す
    refreshAt: (result) => result.nextEnd,
  ).map((result) => result.items);

  @override
  Stream<Challenge?> watchChallenge(String challengeId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'challenges': eqFilter('id', challengeId)},
    fetch: () => _challenge('get_challenge', {'p_challenge': challengeId}),
  );

  @override
  Stream<List<Submission>> watchSubmissions(String challengeId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'challenge_submissions': eqFilter('challenge_id', challengeId)},
    fetch: () async {
      final rows = await _client
          .from('challenge_submissions')
          .select()
          .eq('challenge_id', challengeId);
      return [
        for (final row in rows)
          Submission(
            userId: row['user_id'] as String,
            submittedAt: DateTime.parse(row['submitted_at'] as String),
          ),
      ];
    },
  );

  @override
  Stream<List<Poem>> watchPoems(String challengeId) => liveQuery(
    _client,
    clock: _clock,
    tables: {
      'challenges': eqFilter('id', challengeId),
      'poems': eqFilter('challenge_id', challengeId),
      'challenge_submissions': eqFilter('challenge_id', challengeId),
      'reactions': null,
    },
    fetch: () async {
      final rows = await _client.rpc<List<dynamic>>(
        'challenge_poems',
        params: {'p_challenge': challengeId},
      );
      final challenge = await _challenge('get_challenge', {'p_challenge': challengeId});
      return (
        poems: [for (final row in rows) poemFromJson(Json.from(row as Map), _myId)],
        endsAt: _upcoming(challenge?.endsAt),
      );
    },
    // 締め切りの瞬間に読み込み直すと、全員の句が届く（一斉公開）
    refreshAt: (result) => result.endsAt,
  ).map((result) => result.poems);

  @override
  Future<Challenge> trigger(String roomId) => guard(() async {
    final challengeId = await _client.rpc<String>(
      'trigger_challenge',
      params: {'p_room': roomId},
    );
    final challenge = await _challenge('get_challenge', {'p_challenge': challengeId});
    if (challenge == null) throw const AppException('イベントが見つかりません');
    return challenge;
  });

  @override
  Future<int> resetCooldowns() =>
      guard(() => _client.rpc<int>('reset_trigger_cooldowns'));

  @override
  Future<void> submitPoem({
    required String challengeId,
    required List<String> lines,
  }) => guard(
    () async {
      final error = Poem.validate(lines);
      if (error != null) throw AppException(error);
      final trimmed = [for (final line in lines) line.trim()];
      await _client.from('poems').insert({
        'challenge_id': challengeId,
        'user_id': _client.auth.currentUser?.id,
        'line1': trimmed[0],
        'line2': trimmed[1],
        'line3': trimmed[2],
      });
    },
    codes: const {
      '23505': 'この回はもう投稿済みです',
      // 締め切りを過ぎると、RLS で投稿が拒否される
      '42501': '時間切れです。次の一句をお楽しみに！',
    },
  );

  @override
  Future<void> togglePoemReaction({
    required String poemId,
    required ReactionKind kind,
  }) => guard(
    () async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw const AppException('ログインしてください');
      final match = {'poem_id': poemId, 'user_id': userId, 'kind': kind.name};
      final removed = await _client.from('reactions').delete().match(match).select();
      if (removed.isEmpty) await _client.from('reactions').insert(match);
    },
    codes: const {'42501': 'まだ公開されていません'},
  );
}
