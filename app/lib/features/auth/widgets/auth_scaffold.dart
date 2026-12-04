import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';

/// ログイン・新規登録画面の共通レイアウト（ロゴ＋フォーム）。
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.subtitle, required this.child});

  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '一句。',
                  style: textTheme.displaySmall?.copyWith(fontSize: 44),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(subtitle, style: textTheme.bodyMedium),
                const SizedBox(height: 40),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
