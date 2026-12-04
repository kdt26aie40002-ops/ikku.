import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/app/app.dart';
import 'package:ikku/core/utils/server_clock.dart';
import 'package:ikku/data/mock/mock_seed.dart';
import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('ルームで発動して、投稿して、締め切りで結果発表に切り替わる', (tester) async {
    // スマホくらいの画面サイズで確かめる
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 振動（HapticFeedback）などの端末機能は、テストでは何もしない
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );

    // テストの時間（pump で進む）を、サーバー時刻としても使う
    DateTime now() => tester.binding.clock.now();
    final store = MockStore(
      challengeDuration: const Duration(minutes: 10),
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

    // ホーム: ロゴ、参加中のルーム、開催中のイベントのお知らせ
    expect(find.text('一句。'), findsOneWidget);
    expect(find.text('バイト終わり組'), findsOneWidget);
    expect(find.text('強制ここで一句！ 発動中'), findsOneWidget);

    // まだ一度も発動していないルームを開く
    await tester.tap(find.text('バイト終わり組'));
    await settle(tester);
    expect(find.text('押すと全員に通知が届きます'), findsOneWidget);

    // 発動する（確認シートを挟む）
    await tester.tap(find.text('押すと全員に通知が届きます'));
    await settle(tester);
    await tester.tap(find.text('発動する'));
    await settle(tester);

    // 黒基調の投稿画面
    expect(find.text('ゆうさんが発動しました'), findsOneWidget);
    expect(find.text('投稿状況'), findsOneWidget);
    expect(find.text('0 / 3人が投稿'), findsOneWidget);

    // 一句を投稿する
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'バイト後');
    await tester.enterText(fields.at(1), '財布を見たら');
    await tester.enterText(fields.at(2), '十二円');
    await tester.pump();
    await tester.tap(find.text('投稿する'));
    await settle(tester);
    expect(find.text('投稿しました'), findsOneWidget);
    expect(find.text('1 / 3人が投稿'), findsOneWidget);

    // 締め切り（10分後）になると結果発表に切り替わり、句が公開される
    await tester.pump(const Duration(minutes: 10));
    await settle(tester);
    expect(find.text('結果発表'), findsOneWidget);
    expect(find.text('財布を見たら'), findsOneWidget);

    // 後片付け（タイマーやアニメーションを止める）
    await tester.pumpWidget(const SizedBox.shrink());
    store.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}

/// データの読み込みと画面遷移が落ち着くまで、少しずつ時間を進めて描き直す。
///
/// カウントダウンなど動き続ける表示があるので pumpAndSettle は使えない。
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
