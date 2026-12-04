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
        if (usesMockData)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.lg),
            child: Text(
              'いまは仮データで動いています（サーバー未接続）',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
      ],
    );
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
