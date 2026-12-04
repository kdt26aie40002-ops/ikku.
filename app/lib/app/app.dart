import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'app_frame.dart';
import 'notification_host.dart';
import 'router.dart';

class IkkuApp extends ConsumerWidget {
  const IkkuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: '一句。',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      // 日本語の字形で表示する（漢字が中国語の字形にならないように）
      locale: const Locale('ja', 'JP'),
      supportedLocales: const [Locale('ja', 'JP')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AppFrame(
        child: NotificationHost(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
