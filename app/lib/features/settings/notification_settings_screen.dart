import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/notification_settings.dart';
import '../../data/providers.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    NotificationSettings settings,
  ) async {
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateNotificationSettings(settings);
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('通知設定')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          switch (settings) {
            AsyncData(:final value) => AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SwitchRow(
                    title: '強制ここで一句！',
                    subtitle: 'ルームで発動されたときに通知します',
                    value: value.challenge,
                    onChanged: (on) =>
                        _update(context, ref, value.copyWith(challenge: on)),
                  ),
                  const Divider(indent: AppSpace.lg),
                  _SwitchRow(
                    title: '新着メッセージ',
                    subtitle: 'チャットに新しいメッセージが届いたときに通知します',
                    value: value.messages,
                    onChanged: (on) =>
                        _update(context, ref, value.copyWith(messages: on)),
                  ),
                ],
              ),
            ),
            AsyncError(:final error) => ErrorView(
              error: error,
              onRetry: () => ref.invalidate(notificationSettingsProvider),
            ),
            _ => const LoadingView(),
          },
          const SizedBox(height: AppSpace.lg),
          Text(
            usesMockData
                ? 'いまは仮データで動いているため、プッシュ通知は届きません。'
                : '端末やブラウザで通知を許可していない場合は、本体の設定から許可してください。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
