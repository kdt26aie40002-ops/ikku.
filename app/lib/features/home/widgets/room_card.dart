import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/server_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/pulsing_dot.dart';
import '../../../core/widgets/ticking.dart';
import '../../../core/widgets/unread_badge.dart';
import '../../../data/models/room.dart';
import '../../room/current_room.dart';

/// ホームのルーム一覧の1行。
class RoomCard extends ConsumerWidget {
  const RoomCard({super.key, required this.summary});

  final RoomSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final room = summary.room;
    final lastMessage = summary.lastMessage;
    final now = ref.read(serverClockProvider).now();

    return AppCard(
      onTap: () => openRoom(context, ref, room.id),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          RoomIcon(name: room.name, imageUrl: room.iconUrl, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        room.name,
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      formatListTime(summary.lastActivityAt, now),
                      style: textTheme.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xs),
                Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 15,
                      color: palette.textTertiary,
                    ),
                    const SizedBox(width: 2),
                    Text('${summary.memberCount}人', style: textTheme.bodySmall),
                    if (lastMessage != null) ...[
                      Text('・', style: textTheme.bodySmall),
                      Expanded(
                        child: Text(
                          lastMessage.body,
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    const SizedBox(width: AppSpace.sm),
                    UnreadBadge(count: summary.unreadCount),
                  ],
                ),
                _LiveIndicator(summary: summary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// イベント開催中なら「一句中 のこり 07:12」を出す。
class _LiveIndicator extends StatelessWidget {
  const _LiveIndicator({required this.summary});

  final RoomSummary summary;

  @override
  Widget build(BuildContext context) {
    final challenge = summary.latestChallenge;
    if (challenge == null) return const SizedBox.shrink();
    return Ticking(
      builder: (context, now) {
        if (!challenge.isActiveAt(now)) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.eventBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PulsingDot(size: 6),
                const SizedBox(width: 6),
                Text(
                  '一句中・のこり ${formatCountdown(challenge.remainingAt(now))}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
