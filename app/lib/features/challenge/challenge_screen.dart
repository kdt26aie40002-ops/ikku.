import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/server_clock.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/challenge.dart';
import '../../data/providers.dart';
import 'widgets/challenge_active_view.dart';
import 'widgets/challenge_result_view.dart';

/// 「強制ここで一句！」画面。通常画面とはっきり違う黒基調にする。
///
/// 開催中は投稿画面、締め切りを過ぎたら結果発表に切り替わる。
class ChallengeScreen extends ConsumerWidget {
  const ChallengeScreen({super.key, required this.challengeId});

  final String challengeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = ref.watch(challengeProvider(challengeId));
    return Theme(
      data: AppTheme.event,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: SafeArea(
            child: switch (challenge) {
              AsyncData(value: final challenge?) => _ChallengePhase(
                challenge: challenge,
              ),
              AsyncData() => Column(
                children: [
                  const ChallengeTopBar(),
                  const Expanded(
                    child: Center(
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'イベントが見つかりません',
                        message: '参加していないルームのイベントは見られません。',
                      ),
                    ),
                  ),
                ],
              ),
              AsyncError(:final error) => ErrorView(error: error),
              _ => const LoadingView(),
            },
          ),
        ),
      ),
    );
  }
}

/// 締め切りの瞬間に、投稿画面から結果発表へ切り替える。
class _ChallengePhase extends ConsumerStatefulWidget {
  const _ChallengePhase({required this.challenge});

  final Challenge challenge;

  @override
  ConsumerState<_ChallengePhase> createState() => _ChallengePhaseState();
}

class _ChallengePhaseState extends ConsumerState<_ChallengePhase> {
  Timer? _endTimer;
  late bool _ended;

  @override
  void initState() {
    super.initState();
    _scheduleEnd();
  }

  @override
  void didUpdateWidget(_ChallengePhase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.challenge.endsAt != widget.challenge.endsAt) _scheduleEnd();
  }

  void _scheduleEnd() {
    _endTimer?.cancel();
    final now = ref.read(serverClockProvider).now();
    final remaining = widget.challenge.remainingAt(now);
    _ended = remaining == Duration.zero;
    if (!_ended) {
      _endTimer = Timer(remaining, () {
        if (mounted) setState(() => _ended = true);
      });
    }
  }

  @override
  void dispose() {
    _endTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDurations.slow,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: _ended
          ? ChallengeResultView(
              key: const ValueKey('result'),
              challenge: widget.challenge,
            )
          : ChallengeActiveView(
              key: const ValueKey('active'),
              challenge: widget.challenge,
            ),
    );
  }
}

/// 閉じるボタンとルーム名。閉じてもイベントは続く。
class ChallengeTopBar extends StatelessWidget {
  const ChallengeTopBar({super.key, this.title = ''});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: Row(
        children: [
          IconButton(
            tooltip: '閉じる',
            icon: const Icon(Icons.close_rounded),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.room),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
