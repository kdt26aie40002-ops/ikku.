import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/core/errors/app_exception.dart';
import 'package:ikku/data/mock/mock_challenge_repository.dart';
import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/models/reaction.dart';

import '../helpers/test_store.dart';

void main() {
  late FakeClock clock;
  late MockStore store;
  late MockChallengeRepository repository;

  const poem = ['月曜日', 'もう金曜の', '顔してる'];

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 12, 4, 12));
    store = createTestStore(clock);
    repository = MockChallengeRepository(store);
  });

  tearDown(() => store.dispose());

  group('発動', () {
    test('発動すると3分間のイベントが始まる', () async {
      final challenge = await repository.trigger(testRoomId);

      expect(challenge.triggeredBy.id, alice);
      expect(challenge.duration, const Duration(minutes: 3));
      expect(challenge.nextAvailableAt, clock.now.add(const Duration(hours: 3)));
    });

    test('同時に押されても、発動できるのは最初に受理された1人だけ', () async {
      final results = await Future.wait([
        for (var i = 0; i < 5; i++)
          repository
              .trigger(testRoomId)
              .then<Object>((challenge) => challenge, onError: (Object e) => e),
      ]);

      expect(results.whereType<ChallengeCooldownException>(), hasLength(4));
      expect(store.challenges, hasLength(1));
    });

    test('3時間以内は発動できず、3時間たてば発動できる', () async {
      await repository.trigger(testRoomId);

      clock.advance(const Duration(hours: 2, minutes: 59, seconds: 59));
      await expectLater(
        repository.trigger(testRoomId),
        throwsA(isA<ChallengeCooldownException>()),
      );

      clock.advance(const Duration(seconds: 1));
      await expectLater(repository.trigger(testRoomId), completes);
    });

    test('メンバーでない人は発動も閲覧もできない', () async {
      final challenge = await repository.trigger(testRoomId);
      store.currentUserId = carol;

      await expectLater(
        repository.trigger(testRoomId),
        throwsA(isA<AppException>()),
      );
      expect(await repository.watchChallenge(challenge.id).first, isNull);
      expect(await repository.watchPoems(challenge.id).first, isEmpty);
    });
  });

  group('投稿', () {
    test('締め切りまでは他人の句は見えず、投稿状況だけ見える', () async {
      final challenge = await repository.trigger(testRoomId);
      await repository.submitPoem(challengeId: challenge.id, lines: poem);

      store.currentUserId = bob;
      expect(await repository.watchPoems(challenge.id).first, isEmpty);
      final submissions = await repository.watchSubmissions(challenge.id).first;
      expect(submissions.map((s) => s.userId), [alice]);
    });

    test('締め切りを過ぎると全員の句が一斉に公開される', () async {
      final challenge = await repository.trigger(testRoomId);
      await repository.submitPoem(challengeId: challenge.id, lines: poem);
      store.currentUserId = bob;
      await repository.submitPoem(
        challengeId: challenge.id,
        lines: const ['', 'ボブの句', ''],
      );

      clock.advance(const Duration(minutes: 3));

      final poems = await repository.watchPoems(challenge.id).first;
      expect(poems.map((p) => p.author.id), [alice, bob]);
      final feed = await repository.watchRoomFeed(testRoomId).first;
      expect(feed.single.poems, hasLength(2));
    });

    test('開催中のイベントはタイムラインに出ない', () async {
      await repository.trigger(testRoomId);

      expect(await repository.watchRoomFeed(testRoomId).first, isEmpty);
    });

    test('1人1回しか投稿できない', () async {
      final challenge = await repository.trigger(testRoomId);
      await repository.submitPoem(challengeId: challenge.id, lines: poem);

      await expectLater(
        repository.submitPoem(challengeId: challenge.id, lines: poem),
        throwsA(isA<AppException>()),
      );
    });

    test('締め切り後は投稿できない', () async {
      final challenge = await repository.trigger(testRoomId);
      clock.advance(const Duration(minutes: 3));

      await expectLater(
        repository.submitPoem(challengeId: challenge.id, lines: poem),
        throwsA(isA<AppException>()),
      );
    });

    test('空の句は投稿できないが、音数は制限しない', () async {
      final challenge = await repository.trigger(testRoomId);

      await expectLater(
        repository.submitPoem(challengeId: challenge.id, lines: const ['', ' ', '']),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        repository.submitPoem(
          challengeId: challenge.id,
          lines: const ['字余りでもぜんぜんいい', 'なんでも', 'あり'],
        ),
        completes,
      );
    });

    test('投稿がなくても正常に終了する', () async {
      final challenge = await repository.trigger(testRoomId);
      clock.advance(const Duration(minutes: 3));

      expect(await repository.watchPoems(challenge.id).first, isEmpty);
      final feed = await repository.watchRoomFeed(testRoomId).first;
      expect(feed.single.poems, isEmpty);
    });
  });

  group('待ち時間のリセット（デモ用）', () {
    test('リセットすると、待ち時間中のルームですぐに発動できる', () async {
      await repository.trigger(testRoomId);
      clock.advance(const Duration(minutes: 3));
      await expectLater(
        repository.trigger(testRoomId),
        throwsA(isA<ChallengeCooldownException>()),
      );

      expect(await repository.resetCooldowns(), 1);

      final latest = await repository.watchLatestChallenge(testRoomId).first;
      expect(latest?.nextAvailableAt, clock.now);
      await expectLater(repository.trigger(testRoomId), completes);
    });

    test('開催中のイベントは止めず、締め切りの直後から発動できる', () async {
      final challenge = await repository.trigger(testRoomId);
      clock.advance(const Duration(minutes: 1));

      expect(await repository.resetCooldowns(), 1);

      final latest = await repository.watchLatestChallenge(testRoomId).first;
      expect(latest?.endsAt, challenge.endsAt);
      expect(latest?.nextAvailableAt, challenge.endsAt);
      await expectLater(
        repository.trigger(testRoomId),
        throwsA(isA<ChallengeCooldownException>()),
      );

      clock.advance(const Duration(minutes: 2));
      await expectLater(repository.trigger(testRoomId), completes);
    });

    test('参加していないルームの待ち時間は変わらない', () async {
      await repository.trigger(testRoomId);
      clock.advance(const Duration(minutes: 3));

      store.currentUserId = carol;
      expect(await repository.resetCooldowns(), 0);

      store.currentUserId = bob;
      await expectLater(
        repository.trigger(testRoomId),
        throwsA(isA<ChallengeCooldownException>()),
      );
    });

    test('待ち時間中のルームがなければ何も変えない', () async {
      expect(await repository.resetCooldowns(), 0);

      await repository.trigger(testRoomId);
      clock.advance(const Duration(hours: 3));
      expect(await repository.resetCooldowns(), 0);
    });
  });

  group('リアクション', () {
    test('同じリアクションは重複せず、もう一度押すと取り消せる', () async {
      final challenge = await repository.trigger(testRoomId);
      await repository.submitPoem(challengeId: challenge.id, lines: poem);
      clock.advance(const Duration(minutes: 3));
      final poemId = (await repository.watchPoems(challenge.id).first).single.id;

      store.currentUserId = bob;
      await repository.togglePoemReaction(poemId: poemId, kind: ReactionKind.laugh);
      await repository.togglePoemReaction(poemId: poemId, kind: ReactionKind.fire);
      var reactions = (await repository.watchPoems(challenge.id).first).single.reactions;
      expect(reactions.countOf(ReactionKind.laugh), 1);
      expect(reactions.mine, {ReactionKind.laugh, ReactionKind.fire});

      await repository.togglePoemReaction(poemId: poemId, kind: ReactionKind.laugh);
      reactions = (await repository.watchPoems(challenge.id).first).single.reactions;
      expect(reactions.countOf(ReactionKind.laugh), 0);
      expect(reactions.countOf(ReactionKind.fire), 1);
    });

    test('公開前の他人の句にはリアクションできない', () async {
      final challenge = await repository.trigger(testRoomId);
      await repository.submitPoem(challengeId: challenge.id, lines: poem);
      final poemId = store.poemsOf(challenge.id).single.id;

      store.currentUserId = bob;
      await expectLater(
        repository.togglePoemReaction(poemId: poemId, kind: ReactionKind.heart),
        throwsA(isA<AppException>()),
      );
    });
  });
}
