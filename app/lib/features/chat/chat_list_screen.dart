import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/server_clock.dart';
import '../../core/widgets/avatars.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/unread_badge.dart';
import '../../data/models/room.dart';
import '../../data/providers.dart';

/// 下部ナビゲーションの「メッセージ」タブ。ルームごとのチャットを新しい順に並べる。
class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(myRoomsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.lg,
                  AppSpace.page,
                  AppSpace.sm,
                ),
                child: Text(
                  'メッセージ',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
            switch (rooms) {
              AsyncData(:final value) when value.isEmpty =>
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'まだルームがありません',
                      message: 'ルームに参加すると、ここでメンバーと話せます。',
                    ),
                  ),
                ),
              AsyncData(:final value) => () {
                DateTime lastAt(RoomSummary s) =>
                    s.lastMessage?.createdAt ?? s.room.createdAt;
                final sorted = [...value]
                  ..sort((a, b) => lastAt(b).compareTo(lastAt(a)));
                return SliverList.builder(
                  itemCount: sorted.length,
                  itemBuilder: (context, index) =>
                      _ChatRow(summary: sorted[index]),
                );
              }(),
              AsyncError(:final error) => SliverToBoxAdapter(
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(myRoomsProvider),
                ),
              ),
              _ => const SliverToBoxAdapter(child: LoadingView()),
            },
          ],
        ),
      ),
    );
  }
}

class _ChatRow extends ConsumerWidget {
  const _ChatRow({required this.summary});

  final RoomSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final last = summary.lastMessage;
    final now = ref.read(serverClockProvider).now();
    return Pressable(
      pressedScale: 0.99,
      onTap: () => context.push(AppRoutes.chat(summary.room.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.page,
          vertical: 10,
        ),
        child: Row(
          children: [
            RoomIcon(
              name: summary.room.name,
              imageUrl: summary.room.iconUrl,
              size: 52,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          summary.room.name,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (last != null)
                        Text(
                          formatListTime(last.createdAt, now),
                          style: textTheme.labelSmall,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          last == null
                              ? 'メッセージはまだありません'
                              : '${last.sender.displayName}：${last.body}',
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      UnreadBadge(count: summary.unreadCount),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
