import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/app/app.dart';
import 'package:ikku/core/utils/server_clock.dart';
import 'package:ikku/data/mock/mock_seed.dart';
import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/providers.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show settle;

void main() {
  testWidgets('待ち時間を「n時間n分」で表示し、設定からリセットするとすぐ発動できる', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );

    DateTime now() => tester.binding.clock.now();
    final store = MockStore(
      challengeDuration: const Duration(minutes: 3),
      latency: Duration.zero,
      simulateOthers: false,
      clock: now,
    );
    MockSeed.populate(store);
    store.currentUserId = MockSeed.meId;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockStoreProvider.overrideWithValue(store),
          serverClockProvider.overrideWithValue(ServerClock(deviceNow: now)),
        ],
        child: const IkkuApp(),
      ),
    );
    await settle(tester);

    // ゼミの民は25分前に発動済み → 待ち時間は残り2時間35分
    await tester.tap(find.text('ゼミの民'));
    await settle(tester);
    expect(find.text('次の「強制ここで一句！」まで'), findsOneWidget);
    expect(find.text('2時間35分'), findsOneWidget);

    // マイページの設定から、待ち時間をリセットする
    await tester.tap(find.text('マイページ').last);
    await settle(tester);
    final resetRow = find.text('発動の待ち時間をリセット');
    await tester.ensureVisible(resetRow);
    await settle(tester);
    await tester.tap(resetRow);
    await settle(tester);
    await tester.tap(find.text('リセットする'));
    await settle(tester);
    // ゼミの民（待ち時間中）と高校の同期（開催中）の2つ
    expect(find.text('2件のルームで待ち時間をリセットしました'), findsOneWidget);

    // ルームに戻ると、すぐに発動できる
    await tester.tap(find.text('ルーム').last);
    await settle(tester);
    expect(find.text('2時間35分'), findsNothing);
    expect(find.text('押すと全員に通知が届きます'), findsOneWidget);

    // 後片付け（タイマーやアニメーションを止める）
    await tester.pumpWidget(const SizedBox.shrink());
    store.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
