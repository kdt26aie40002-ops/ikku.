import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/pulsing_dot.dart';
import '../../../data/models/challenge.dart';

/// 「〇〇で強制ここで一句！発動中」のお知らせ。押すと投稿画面へ。
class ActiveChallengeBanner extends StatelessWidget {
  const ActiveChallengeBanner({
    super.key,
    required this.roomName,
    required this.challenge,
    required this.now,
  });

  final String roomName;
  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.eventBackground,
      onTap: () => context.push(AppRoutes.challenge(challenge.id)),
      child: Row(
        children: [
          const PulsingDot(),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '強制ここで一句！ 発動中',
                  style: textTheme.titleSmall?.copyWith(color: AppColors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  '$roomName・のこり ${formatCountdown(challenge.remainingAt(now))}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.eventTextSecondary,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.white),
        ],
      ),
    );
  }
}
