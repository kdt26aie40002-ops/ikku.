import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/notifications/browser_notifications.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';

const _dismissedKey = 'ikku.notificationPrompt.dismissed';

/// 「あとで」を押したか（このブラウザに覚えておく）。
final notificationPromptDismissedProvider =
    NotifierProvider<NotificationPromptDismissedNotifier, bool>(
      NotificationPromptDismissedNotifier.new,
    );

class NotificationPromptDismissedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(keyValueStoreProvider).read(_dismissedKey) == 'true';

  void dismiss() {
    ref.read(keyValueStoreProvider).write(_dismissedKey, 'true');
    state = true;
  }
}

/// ブラウザの通知の許可を求めて、結果を知らせる。
Future<void> requestNotificationPermission(
  BuildContext context,
  WidgetRef ref,
) async {
  final result = await ref.read(notificationPermissionProvider.notifier).request();
  if (!context.mounted) return;
  showMessage(context, switch (result) {
    BrowserNotificationPermission.granted => '通知をオンにしました',
    BrowserNotificationPermission.denied =>
      '通知がブロックされています。ブラウザのサイト設定から許可できます',
    _ => '通知は設定画面からいつでもオンにできます',
  });
}

/// まだ通知を許可していない人に、オンにするよう促すカード。
class NotificationPromptCard extends ConsumerWidget {
  const NotificationPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permission = ref.watch(notificationPermissionProvider);
    final dismissed = ref.watch(notificationPromptDismissedProvider);
    if (permission != BrowserNotificationPermission.notAsked || dismissed) {
      return const SizedBox.shrink();
    }
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_outlined, size: 22),
                const SizedBox(width: AppSpace.sm),
                Expanded(child: Text('通知をオンにしよう', style: textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '友達が「強制ここで一句！」を押したとき、ほかの画面を見ていてもすぐに気づけます。',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                AppButton(
                  label: 'オンにする',
                  compact: true,
                  expanded: false,
                  onPressed: () => requestNotificationPermission(context, ref),
                ),
                const SizedBox(width: AppSpace.sm),
                AppButton(
                  label: 'あとで',
                  variant: AppButtonVariant.secondary,
                  compact: true,
                  expanded: false,
                  onPressed: () =>
                      ref.read(notificationPromptDismissedProvider.notifier).dismiss(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
