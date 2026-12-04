import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/utils/server_clock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web で「/#/home」ではなく「/home」のような普通の URL にする（招待リンク用）
  usePathUrlStrategy();
  final clock = ServerClock();
  if (AppConfig.hasSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    unawaited(_calibrate(clock, Supabase.instance.client));
  }
  runApp(
    ProviderScope(
      overrides: [serverClockProvider.overrideWithValue(clock)],
      child: const IkkuApp(),
    ),
  );
}

/// 端末の時計のずれを、サーバー時刻で補正する（カウントダウン表示用）。
Future<void> _calibrate(ServerClock clock, SupabaseClient client) async {
  try {
    final requestedAt = DateTime.now();
    final serverTime = await client.rpc<String>('server_now');
    clock.calibrate(
      serverTime: DateTime.parse(serverTime),
      requestedAt: requestedAt,
      receivedAt: DateTime.now(),
    );
  } catch (error) {
    debugPrint('サーバー時刻を取得できませんでした: $error');
  }
}
