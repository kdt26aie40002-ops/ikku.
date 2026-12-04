import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/avatars.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/unread_badge.dart';
import '../../data/models/room.dart';
import '../../data/providers.dart';
import 'widgets/challenge_trigger_card.dart';
import 'widgets/invite_panel.dart';
import 'widgets/room_feed.dart';
import 'widgets/room_switcher_sheet.dart';

/// ルーム画面。メンバー、「強制ここで一句！」ボタン、チャットへの入口、最近の一句。
class RoomScreen extends ConsumerWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider(roomId));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch (room) {
          AsyncData(value: final room?) => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _RoomHeader(room: room)),
              SliverToBoxAdapter(child: _MembersRow(room: room)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.sm,
                  AppSpace.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: ChallengeTriggerCard(room: room),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.md,
                  AppSpace.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: _ChatEntry(room: room)),
              ),
              const SliverToBoxAdapter(child: SectionHeader(title: '最近の一句')),
              RoomFeedSliver(roomId: room.id),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xxl)),
            ],
          ),
          AsyncData() => const Center(
            child: EmptyState(
              icon: Icons.meeting_room_outlined,
              title: 'ルームが見つかりません',
              message: '退出したか、削除された可能性があります。',
            ),
          ),
          AsyncError(:final error) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(roomProvider(roomId)),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _RoomHeader extends ConsumerWidget {
  const _RoomHeader({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final unread = ref.watch(roomSummaryProvider(room.id))?.unreadCount ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.md,
        AppSpace.sm,
        AppSpace.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              pressedScale: 0.98,
              semanticLabel: 'ルームを切り替える',
              onTap: () => showRoomSwitcher(context, currentRoomId: room.id),
              child: Row(
                children: [
                  RoomIcon(name: room.name, imageUrl: room.iconUrl, size: 40),
                  const SizedBox(width: AppSpace.md),
                  Flexible(
                    child: Text(
                      room.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, color: palette.textSecondary),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'チャット',
            onPressed: () => context.push(AppRoutes.chat(room.id)),
            icon: BadgedIcon(
              count: unread,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
            ),
          ),
          IconButton(
            tooltip: 'ルーム情報',
            onPressed: () => context.push(AppRoutes.roomInfo(room.id)),
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
    );
  }
}

/// メンバーのプロフィール画像を横に並べる。最後に「招待」ボタン。
class _MembersRow extends ConsumerWidget {
  const _MembersRow({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final members = ref.watch(roomMembersProvider(room.id)).value ?? const [];
    final labelStyle = textTheme.labelSmall?.copyWith(
      color: palette.textSecondary,
    );
    return SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.page,
          vertical: AppSpace.sm,
        ),
        children: [
          for (final member in members)
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.md),
              child: SizedBox(
                width: 52,
                child: Column(
                  children: [
                    UserAvatar(
                      name: member.user.displayName,
                      imageUrl: member.user.avatarUrl,
                      size: 44,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      member.user.displayName,
                      style: labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          Pressable(
            semanticLabel: '友達を招待',
            onTap: () =>
                showInviteSheet(context, roomId: room.id, roomName: room.name),
            child: SizedBox(
              width: 52,
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.border, width: 1.5),
                    ),
                    child: Icon(Icons.add_rounded, color: palette.textSecondary),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  ExcludeSemantics(child: Text('招待', style: labelStyle)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatEntry extends ConsumerWidget {
  const _ChatEntry({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final summary = ref.watch(roomSummaryProvider(room.id));
    final last = summary?.lastMessage;
    return AppCard(
      onTap: () => context.push(AppRoutes.chat(room.id)),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.chat_bubble_outline_rounded, size: 22),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('チャット', style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  last == null
                      ? 'まだメッセージはありません'
                      : '${last.sender.displayName}：${last.body}',
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          UnreadBadge(count: summary?.unreadCount ?? 0),
          const SizedBox(width: AppSpace.xs),
          Icon(Icons.chevron_right_rounded, color: palette.textTertiary),
        ],
      ),
    );
  }
}
