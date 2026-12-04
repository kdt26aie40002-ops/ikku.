import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/challenge.dart';
import '../../../data/providers.dart';
import '../../../shared/poem_card.dart';

/// ルームの「最近の一句」。終了したイベントごとに、公開された川柳を並べる。
class RoomFeedSliver extends ConsumerWidget {
  const RoomFeedSliver({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(roomFeedProvider(roomId));
    return switch (feed) {
      AsyncData(:final value) when value.isEmpty => const SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.edit_note_rounded,
          title: 'まだ一句もありません',
          message: 'だれかが「強制ここで一句！」を押すと、\n全員の10分間が始まります。',
        ),
      ),
      AsyncData(:final value) => SliverList.builder(
        itemCount: value.length,
        itemBuilder: (context, index) => _ChallengeSection(item: value[index]),
      ),
      AsyncError(:final error) => SliverToBoxAdapter(
        child: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(roomFeedProvider(roomId)),
        ),
      ),
      _ => const SliverToBoxAdapter(child: LoadingView()),
    };
  }
}

class _ChallengeSection extends StatelessWidget {
  const _ChallengeSection({required this.item});

  final ChallengeFeedItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final challenge = item.challenge;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        0,
        AppSpace.page,
        AppSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: () => context.push(AppRoutes.challenge(challenge.id)),
            pressedScale: 0.99,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: Row(
                children: [
                  Text(
                    '${formatMonthDay(challenge.startedAt)} ${formatClock(challenge.startedAt)}',
                    style: textTheme.labelMedium,
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      '${challenge.triggeredBy.displayName}さんが発動',
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text('${item.poems.length}句', style: textTheme.labelMedium),
                ],
              ),
            ),
          ),
          if (item.poems.isEmpty)
            AppCard(
              child: Text('この回は誰も詠みませんでした…', style: textTheme.bodySmall),
            )
          else
            for (final poem in item.poems)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.md),
                child: PoemCard(poem: poem),
              ),
        ],
      ),
    );
  }
}
