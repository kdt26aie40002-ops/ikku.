import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/app/app.dart';
import 'package:ikku/core/storage/key_value_store.dart';
import 'package:ikku/core/utils/server_clock.dart';
import 'package:ikku/data/mock/mock_challenge_repository.dart';
import 'package:ikku/data/mock/mock_chat_repository.dart';
import 'package:ikku/data/mock/mock_seed.dart';
import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('別のウィンドウで発動・メッセージがあると、画面の上に知らせる', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );

    DateTime now() => tester.binding.clock.now();
    final browser = MemoryStorageArea();
    MockStore openWindow(String userId) => MockStore(
      challengeDuration: const Duration(minutes: 10),
      latency: Duration.zero,
      simulateOthers: false,
      storage: MemoryKeyValueStore(browser),
      clock: now,
    )..open(seed: MockSeed.populate)..currentUserId = userId;

    // 画面に出すのは「ゆう」のウィンドウ。「みお」のウィンドウは裏で操作する
    final yuu = openWindow(MockSeed.meId);
    final mio = openWindow('user-mio');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockStoreProvider.overrideWithValue(yuu),
          serverClockProvider.overrideWithValue(ServerClock(deviceNow: now)),
        ],
        child: const IkkuApp(),
      ),
    );
    await settle(tester);
    expect(find.text('参加中のルーム'), findsOneWidget);

    // みおが「バイト終わり組」で発動する
    await MockChallengeRepository(mio).trigger('room-baito');
    await settle(tester);
    expect(find.text('強制ここで一句！'), findsOneWidget);
    expect(find.textContaining('みおさんが「バイト終わり組」で発動しました'), findsOneWidget);

    // お知らせを押すと投稿画面が開く
    await tester.tap(find.textContaining('みおさんが「バイト終わり組」で発動しました'));
    await settle(tester);
    expect(find.text('みおさんが発動しました'), findsOneWidget);

    // みおがメッセージを送ると、投稿画面の上にも知らせる
    await MockChatRepository(mio).sendMessage(roomId: 'room-baito', body: '一句できた？');
    await settle(tester);
    expect(find.text('みお：一句できた？'), findsOneWidget);

    // 後片付け
    await tester.pumpWidget(const SizedBox.shrink());
    yuu.dispose();
    mio.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
