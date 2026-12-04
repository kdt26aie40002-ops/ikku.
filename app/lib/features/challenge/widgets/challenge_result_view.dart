import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/challenge.dart';
import '../../../data/providers.dart';
import '../../../shared/poem_card.dart';
import '../challenge_screen.dart';

/// 結果発表。締め切りと同時に、全員の句を一斉に公開する。
class ChallengeResultView extends ConsumerWidget {
  const ChallengeResultView({super.key, required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final room = ref.watch(roomProvider(challenge.roomId)).value;
    final poems = ref.watch(poemsProvider(challenge.id));

    return Column(
      children: [
        ChallengeTopBar(title: room?.name ?? ''),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.sm,
                    AppSpace.page,
                    AppSpace.xl,
                  ),
                  child: Column(
                    children: [
                      Text(
                        '結果発表',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: palette.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${formatMonthDay(challenge.startedAt)} ${formatClock(challenge.startedAt)}・${challenge.triggeredBy.displayName}さんが発動',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              switch (poems) {
                AsyncData(:final value) when value.isEmpty =>
                  const SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.hourglass_empty_rounded,
                      title: '今回は誰も詠みませんでした…',
                      message: '次の「強制ここで一句！」に期待しよう。',
                    ),
                  ),
                AsyncData(:final value) => SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
                  sliver: SliverList.builder(
                    itemCount: value.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.md),
                      child: _RevealIn(
                        order: index,
                        child: PoemCard(poem: value[index]),
                      ),
                    ),
                  ),
                ),
                AsyncError(:final error) => SliverToBoxAdapter(
                  child: ErrorView(error: error),
                ),
                _ => const SliverToBoxAdapter(child: LoadingView()),
              },
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.page),
                  child: AppButton(
                    label: 'ルームに戻る',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.room),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 句を1枚ずつ順番に、ふわっと出す。
class _RevealIn extends StatefulWidget {
  const _RevealIn({required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  State<_RevealIn> createState() => _RevealInState();
}

class _RevealInState extends State<_RevealIn> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: 120 * widget.order.clamp(0, 8)), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: AppDurations.slow,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.06),
        duration: AppDurations.slow,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
