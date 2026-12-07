import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pressable.dart';
import '../../data/providers.dart';

/// 設定の項目一覧。マイページと設定画面で共通。
class SettingsMenu extends ConsumerWidget {
  const SettingsMenu({super.key, this.includeProfile = false});

  /// 「プロフィール編集」も並べるか（マイページには専用ボタンがあるので出さない）。
  final bool includeProfile;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'ログアウトしますか？',
      confirmLabel: 'ログアウト',
    );
    if (!confirmed) return;
    try {
      // ログアウトすると、ルーターがログイン画面へ移す
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (includeProfile) ...[
                _MenuRow(
                  icon: Icons.badge_outlined,
                  label: 'プロフィール編集',
                  onTap: () => context.push(AppRoutes.editProfile),
                ),
                const Divider(indent: 56),
              ],
              _MenuRow(
                icon: Icons.notifications_none_rounded,
                label: '通知設定',
                onTap: () => context.push(AppRoutes.notificationSettings),
              ),
              const Divider(indent: 56),
              _MenuRow(
                icon: Icons.manage_accounts_outlined,
                label: 'アカウント設定',
                onTap: () => context.push(AppRoutes.accountSettings),
              ),
              const Divider(indent: 56),
              _MenuRow(
                icon: Icons.logout_rounded,
                label: 'ログアウト',
                showChevron: false,
                onTap: () => _signOut(context, ref),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.timer_off_outlined,
                label: '発動の待ち時間をリセット',
                showChevron: false,
                onTap: () => _resetCooldowns(context, ref),
              ),
              if (usesMockData) ...[
                const Divider(indent: 56),
                _MenuRow(
                  icon: Icons.restart_alt_rounded,
                  label: 'デモデータを初期状態に戻す',
                  showChevron: false,
                  onTap: () => _resetDemo(context, ref),
                ),
              ],
            ],
          ),
        ),
        if (usesMockData)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.md),
            child: Text(
              'デモ版：データはこのブラウザの中だけに保存されます（サーバー未接続）',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
      ],
    );
  }

  Future<void> _resetCooldowns(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmSheet(
      context,
      title: '発動の待ち時間をリセットしますか？',
      message: '参加しているすべてのルームで待ち時間がなくなり、'
          'メンバー全員がすぐに「強制ここで一句！」を発動できるようになります。'
          '開催中のイベントは締め切りまで続きます。',
      confirmLabel: 'リセットする',
    );
    if (!confirmed || !context.mounted) return;
    try {
      final count = await ref.read(challengeRepositoryProvider).resetCooldowns();
      if (!context.mounted) return;
      showMessage(
        context,
        count > 0 ? '$count件のルームで待ち時間をリセットしました' : '待ち時間中のルームはありません',
      );
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  Future<void> _resetDemo(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'デモデータを初期状態に戻しますか？',
      message: '作ったルーム・投稿した句・メッセージがすべて消えて、最初のサンプルに戻ります。'
          '同じブラウザで開いているほかのウィンドウにも反映されます。',
      confirmLabel: '初期状態に戻す',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    ref.read(demoControllerProvider).reset();
    showMessage(context, 'デモデータを初期状態に戻しました');
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Pressable(
      pressedScale: 0.99,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 22, color: palette.textSecondary),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
            if (showChevron)
              Icon(Icons.chevron_right_rounded, color: palette.textTertiary),
          ],
        ),
      ),
    );
  }
}
