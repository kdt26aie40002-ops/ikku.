import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/ticking.dart';
import '../../data/models/room.dart';
import '../../data/providers.dart';
import '../notifications/widgets/notification_prompt_card.dart';
import '../room/current_room.dart';
import '../room/widgets/invite_panel.dart';
import 'widgets/active_challenge_banner.dart';
import 'widgets/create_room_sheet.dart';
import 'widgets/join_room_form.dart';
import 'widgets/room_card.dart';

/// ホーム。参加中のルームと、いま開催中の「強制ここで一句！」を出す。
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _createRoom(BuildContext context, WidgetRef ref) async {
    final room = await showCreateRoomSheet(context);
    if (room == null || !context.mounted) return;
    openRoom(context, ref, room.id);
    // 作ったらそのまま友達を招待できるようにする
    await showInviteSheet(context, roomId: room.id, roomName: room.name);
  }

  Future<void> _joinRoom(BuildContext context, WidgetRef ref) async {
    final room = await showJoinRoomSheet(context);
    if (room == null || !context.mounted) return;
    openRoom(context, ref, room.id);
    showMessage(context, '「${room.name}」に参加しました');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(myRoomsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.md,
                  AppSpace.sm,
                  AppSpace.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('一句。', style: textTheme.displaySmall),
                      ),
                    ),
                    IconButton(
                      tooltip: '設定',
                      onPressed: () => context.push(AppRoutes.settings),
                      icon: const Icon(Icons.settings_outlined),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              sliver: SliverList.list(
                children: [
                  _ActiveChallenges(rooms: rooms.value ?? const []),
                  _CreateRoomCard(onTap: () => _createRoom(context, ref)),
                  const SizedBox(height: AppSpace.md),
                  AppButton(
                    label: '招待コードで参加',
                    icon: Icons.key_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _joinRoom(context, ref),
                  ),
                  const NotificationPromptCard(),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: '参加中のルーム',
                trailing: rooms.value == null ? null : '${rooms.value!.length}',
              ),
            ),
            ...switch (rooms) {
              AsyncData(:final value) when value.isEmpty => [
                const SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.group_add_outlined,
                    title: 'まだルームがありません',
                    message: 'ルームをつくって友達を招待するか、\n届いた招待コードで参加しよう。',
                  ),
                ),
              ],
              AsyncData(:final value) => [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
                  sliver: SliverList.separated(
                    itemCount: value.length,
                    itemBuilder: (context, index) =>
                        RoomCard(summary: value[index]),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.md),
                  ),
                ),
              ],
              AsyncError(:final error) => [
                SliverToBoxAdapter(
                  child: ErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(myRoomsProvider),
                  ),
                ),
              ],
              _ => [const SliverToBoxAdapter(child: LoadingView())],
            },
            const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xxl)),
          ],
        ),
      ),
    );
  }
}

/// 開催中の「強制ここで一句！」があれば、いちばん上に知らせる。
class _ActiveChallenges extends StatelessWidget {
  const _ActiveChallenges({required this.rooms});

  final List<RoomSummary> rooms;

  @override
  Widget build(BuildContext context) {
    return Ticking(
      builder: (context, now) {
        final active = [
          for (final summary in rooms)
            if (summary.latestChallenge?.isActiveAt(now) ?? false) summary,
        ];
        return Column(
          children: [
            for (final summary in active)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.md),
                child: ActiveChallengeBanner(
                  roomName: summary.room.name,
                  challenge: summary.latestChallenge!,
                  now: now,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CreateRoomCard extends StatelessWidget {
  const _CreateRoomCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      color: palette.primary,
      padding: const EdgeInsets.all(AppSpace.page),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ルームをつくる',
                  style: textTheme.titleLarge?.copyWith(color: palette.onPrimary),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  '友達を招待して、突然の一句を。',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.onPrimary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_rounded, color: AppColors.ink, size: 28),
          ),
        ],
      ),
    );
  }
}
