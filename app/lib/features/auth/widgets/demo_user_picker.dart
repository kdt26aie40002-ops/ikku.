import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/providers.dart';

/// デモ版のログイン画面に出す、サンプルのユーザー一覧。押すとそのユーザーでログインする。
///
/// ログイン中のユーザーはタブ（ウィンドウ）ごとに分かれるので、別のウィンドウで
/// 別のユーザーを選ぶと、二人で使ったときの通知やチャットを試せる。
class DemoUserPicker extends ConsumerStatefulWidget {
  const DemoUserPicker({super.key});

  @override
  ConsumerState<DemoUserPicker> createState() => _DemoUserPickerState();
}

class _DemoUserPickerState extends ConsumerState<DemoUserPicker> {
  String? _signingInAs;

  Future<void> _signIn(String userId) async {
    setState(() => _signingInAs = userId);
    try {
      // ログインできたら、ルーターが元の画面（またはホーム）へ移す
      await ref.read(demoControllerProvider).signInAs(userId);
    } catch (error) {
      if (mounted) showMessage(context, errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _signingInAs = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final users = ref.watch(demoControllerProvider).demoUsers;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('デモユーザーでログイン', style: textTheme.titleSmall),
          const SizedBox(height: AppSpace.xs),
          Text(
            '別のウィンドウで別のユーザーを選ぶと、通知やチャットを二人で試せます。',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.md,
            runSpacing: AppSpace.md,
            children: [
              for (final user in users)
                Pressable(
                  semanticLabel: '${user.displayName}としてログイン',
                  onTap: _signingInAs == null ? () => _signIn(user.id) : null,
                  child: SizedBox(
                    width: 56,
                    child: Column(
                      children: [
                        AnimatedOpacity(
                          duration: AppDurations.fast,
                          opacity: _signingInAs == null || _signingInAs == user.id
                              ? 1
                              : 0.4,
                          child: UserAvatar(
                            name: user.displayName,
                            imageUrl: user.avatarUrl,
                            size: 48,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        ExcludeSemantics(
                          child: Text(
                            user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            'メールでログインする場合は you@example.com（ゆう）など。パスワードは8文字以上なら何でも通ります。',
            style: textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
