import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/server_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/pulsing_dot.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ticking.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/room.dart';
import '../../../data/providers.dart';

const _cardHeight = 168.0;

/// 開催中・発動制限中のカードの中身の最低限の高さ（ボタンと高さをそろえる）。
const _contentMinHeight = _cardHeight - AppSpace.xl * 2;

/// ルーム画面の主役。「強制ここで一句！」ボタン（開催中・発動制限中の表示も兼ねる）。
class ChallengeTriggerCard extends ConsumerStatefulWidget {
  const ChallengeTriggerCard({super.key, required this.room});

  final Room room;

  @override
  ConsumerState<ChallengeTriggerCard> createState() =>
      _ChallengeTriggerCardState();
}

class _ChallengeTriggerCardState extends ConsumerState<ChallengeTriggerCard> {
  bool _triggering = false;

  Future<void> _trigger() async {
    final confirmed = await showConfirmSheet(
      context,
      title: '強制ここで一句！',
      message: 'ルームの全員に通知が届き、\n10分間の投稿タイムが始まります。',
      confirmLabel: '発動する',
    );
    if (!confirmed || !mounted) return;

    setState(() => _triggering = true);
    HapticFeedback.mediumImpact();
    try {
      final challenge = await ref
          .read(challengeRepositoryProvider)
          .trigger(widget.room.id);
      if (mounted) context.push(AppRoutes.challenge(challenge.id));
    } on ChallengeCooldownException catch (error) {
      if (mounted) _handleCooldown(error);
    } catch (error) {
      if (mounted) showMessage(context, errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _triggering = false);
    }
  }

  /// ほぼ同時に誰かが押して、先にサーバーで受理された場合など。
  void _handleCooldown(ChallengeCooldownException error) {
    final now = ref.read(serverClockProvider).now();
    final latest = ref.read(latestChallengeProvider(widget.room.id)).value;
    if (latest != null && latest.isActiveAt(now)) {
      showMessage(
        context,
        'タッチの差で${latest.triggeredBy.displayName}さんが先に発動しました！',
      );
      context.push(AppRoutes.challenge(latest.id));
    } else {
      showMessage(context, '${formatClock(error.availableAt)} から発動できます');
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(latestChallengeProvider(widget.room.id));
    return switch (latest) {
      AsyncData(:final value) => Ticking(
        builder: (context, now) => switch (TriggerAvailability.of(value, now)) {
          TriggerAvailable() => _ReadyButton(
            loading: _triggering,
            onPressed: _trigger,
          ),
          TriggerActive(:final challenge) => _ActiveCard(
            challenge: challenge,
            now: now,
          ),
          TriggerCoolingDown(:final availableAt) => _CooldownCard(
            availableAt: availableAt,
            now: now,
          ),
        },
      ),
      AsyncError(:final error) => AppCard(
        child: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(latestChallengeProvider(widget.room.id)),
        ),
      ),
      _ => Container(
        height: _cardHeight,
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
    };
  }
}

class _ReadyButton extends StatelessWidget {
  const _ReadyButton({required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: loading ? null : onPressed,
      semanticLabel: '強制ここで一句！を発動する',
      child: Container(
        height: _cardHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.eventBackground,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: loading
            ? const Center(
                child: SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.white,
                  ),
                ),
              )
            : const ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bolt_rounded, color: AppColors.white, size: 30),
                    SizedBox(height: AppSpace.sm),
                    Text(
                      '強制ここで一句！',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                        color: AppColors.white,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '押すと全員に通知が届きます',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.eventTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.challenge, required this.now});

  final Challenge challenge;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.eventBackground,
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpace.xl),
      onTap: () => context.push(AppRoutes.challenge(challenge.id)),
      // 文字が大きい設定や狭い画面でもはみ出さないよう、高さは最低限だけ決める
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _contentMinHeight),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      PulsingDot(),
                      SizedBox(width: AppSpace.sm),
                      Flexible(
                        child: Text(
                          '強制ここで一句！ 発動中',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'のこり ${formatCountdown(challenge.remainingAt(now))}',
                      maxLines: 1,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    '${challenge.triggeredBy.displayName}さんが発動しました',
                    style: const TextStyle(
                      color: AppColors.eventTextSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                '参加する',
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CooldownCard extends StatelessWidget {
  const _CooldownCard({required this.availableAt, required this.now});

  final DateTime availableAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpace.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: _contentMinHeight,
          minWidth: double.infinity,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '次の「強制ここで一句！」まで',
              style: textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatCountdown(availableAt.difference(now)),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: palette.text,
                  fontFeatures: tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              '${formatClock(availableAt)} から発動できます（1ルーム1時間に1回）',
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
