import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../settings/widgets/profile_form.dart';

/// 新規登録のあとに、ユーザー名とプロフィール画像を決める画面。
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.xl),
          children: [
            const SizedBox(height: AppSpace.xxl),
            Text('プロフィールを設定', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpace.sm),
            Text(
              'ルームのメンバーに表示される名前とアイコンです。あとから変更できます。',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpace.xxl),
            // 保存するとプロフィールが揃うので、ルーターがホームへ移す
            const ProfileForm(submitLabel: 'はじめる'),
          ],
        ),
      ),
    );
  }
}
