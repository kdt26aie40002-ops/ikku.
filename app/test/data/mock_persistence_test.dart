import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/core/errors/app_exception.dart';
import 'package:ikku/core/storage/key_value_store.dart';
import 'package:ikku/data/mock/mock_challenge_repository.dart';
import 'package:ikku/data/mock/mock_chat_repository.dart';
import 'package:ikku/data/mock/mock_room_repository.dart';
import 'package:ikku/data/mock/mock_seed.dart';
import 'package:ikku/data/mock/mock_store.dart';

void main() {
  late MemoryStorageArea browser;
  final opened = <MockStore>[];

  /// 同じブラウザで新しいタブを開く（または再読み込みする）。
  MockStore openTab({
    MemoryKeyValueStore? storage,
    bool simulateOthers = false,
    Duration challengeDuration = const Duration(minutes: 3),
  }) {
    final store = MockStore(
      challengeDuration: challengeDuration,
      latency: Duration.zero,
      simulateOthers: simulateOthers,
      storage: storage ?? MemoryKeyValueStore(browser),
      random: _FixedRandom(),
    )..open(seed: MockSeed.populate);
    opened.add(store);
    return store;
  }

  setUp(() => browser = MemoryStorageArea());

  tearDown(() {
    for (final store in opened) {
      store.dispose();
    }
    opened.clear();
  });

  test('再読み込みしても、作ったルームやメッセージが残る', () async {
    final storage = MemoryKeyValueStore(browser);
    final first = openTab(storage: storage)..currentUserId = MockSeed.meId;
    final room = await MockRoomRepository(first).createRoom(name: '保存テスト');
    await MockChatRepository(first).sendMessage(roomId: room.id, body: 'こんにちは');
    first.dispose();

    // 同じタブで読み込み直す（ログイン状態もタブに残る）
    final reloaded = openTab(storage: storage);
    expect(reloaded.currentUserId, MockSeed.meId);
    expect(reloaded.rooms[room.id]?.name, '保存テスト');
    expect(
      reloaded.messages.values.where((m) => m.roomId == room.id).single.body,
      'こんにちは',
    );
  });

  test('ログイン中のユーザーはタブごとに分かれる', () {
    final tabA = openTab()..currentUserId = MockSeed.meId;
    final tabB = openTab();

    expect(tabB.currentUserId, isNull);
    tabB.currentUserId = 'user-mio';
    expect(tabA.currentUserId, MockSeed.meId);
  });

  test('ほかのタブでの変更がすぐに反映される', () async {
    final tabA = openTab()..currentUserId = MockSeed.meId;
    final tabB = openTab()..currentUserId = 'user-mio';
    final changes = <void>[];
    final subscription = tabA.watch(() => tabA.challenges.length).listen(changes.add);
    await pumpEventQueue();

    final challenge = await MockChallengeRepository(tabB).trigger('room-baito');
    await pumpEventQueue();

    expect(tabA.challenges[challenge.id]?.triggeredById, 'user-mio');
    expect(changes, hasLength(2));
    await subscription.cancel();
  });

  test('ほかのタブで先に発動されていたら、こちらでは発動できない', () async {
    final tabA = openTab()..currentUserId = MockSeed.meId;
    final tabB = openTab()..currentUserId = 'user-mio';

    await MockChallengeRepository(tabB).trigger('room-baito');
    await pumpEventQueue();

    await expectLater(
      MockChallengeRepository(tabA).trigger('room-baito'),
      throwsA(isA<ChallengeCooldownException>()),
    );
  });

  test('ほかのタブでログイン中のユーザーは、自動で投稿しない', () async {
    // バイト終わり組のメンバー: みお・ゆう・りん
    final tabA = openTab(
      simulateOthers: true,
      challengeDuration: const Duration(milliseconds: 300),
    )..currentUserId = MockSeed.meId;
    openTab().currentUserId = 'user-mio';

    final challenge = await MockChallengeRepository(tabA).trigger('room-baito');
    await Future<void>.delayed(const Duration(milliseconds: 500));

    final authors = tabA.poemsOf(challenge.id).map((p) => p.authorId);
    expect(authors, contains('user-rin'));
    expect(authors, isNot(contains('user-mio')));
  });

  test('初期状態に戻すと、ほかのタブにも反映される', () async {
    final tabA = openTab()..currentUserId = MockSeed.meId;
    final tabB = openTab()..currentUserId = MockSeed.meId;
    await MockRoomRepository(tabA).createRoom(name: '消えるルーム');
    await pumpEventQueue();
    expect(tabB.rooms.values.map((r) => r.name), contains('消えるルーム'));

    tabA.reset();
    await pumpEventQueue();

    expect(tabB.rooms.values.map((r) => r.name), isNot(contains('消えるルーム')));
    expect(tabB.currentUserId, MockSeed.meId);
  });

  test('待ち時間のリセットは保存され、ほかのタブにも反映される', () async {
    // ゼミの民は25分前に発動済みで待ち時間中、高校の同期はイベント開催中
    final tabA = openTab()..currentUserId = MockSeed.meId;
    final tabB = openTab()..currentUserId = 'user-mio';
    await expectLater(
      MockChallengeRepository(tabB).trigger('room-zemi'),
      throwsA(isA<ChallengeCooldownException>()),
    );

    expect(await MockChallengeRepository(tabA).resetCooldowns(), 2);
    await pumpEventQueue();

    final reloaded = openTab()..currentUserId = MockSeed.meId;
    final zemi = reloaded.challenges['challenge-zemi-2']!;
    expect(zemi.nextAvailableAt.isAfter(DateTime.now()), isFalse);
    await expectLater(MockChallengeRepository(tabB).trigger('room-zemi'), completes);
  });

  test('待ち時間を持たない古い保存データは、発動時刻から待ち時間を決める', () {
    final storage = MemoryKeyValueStore(browser);
    openTab(storage: storage);
    final json = jsonDecode(storage.read('ikku.demo.snapshot')!) as Map;
    for (final challenge in json['challenges'] as List) {
      (challenge as Map).remove('nextAvailableAt');
    }
    storage.write('ikku.demo.snapshot', jsonEncode(json));

    final reloaded = openTab(storage: storage);
    final zemi = reloaded.challenges['challenge-zemi-2']!;
    expect(zemi.nextAvailableAt, zemi.startedAt.add(MockStore.cooldown));
  });

  test('壊れた保存データは使わず、初期データで始める', () {
    final storage = MemoryKeyValueStore(browser)
      ..write('ikku.demo.snapshot', '{これはJSONではない');

    final store = openTab(storage: storage);

    expect(store.rooms, contains('room-zemi'));
  });
}

/// 自動投稿のタイミングを決まった値にする。
class _FixedRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) => 0;
}
