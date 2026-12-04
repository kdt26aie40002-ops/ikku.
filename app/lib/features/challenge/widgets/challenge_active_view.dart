import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/poem.dart';
import '../../../data/providers.dart';
import '../../../shared/senryu_text.dart';
import '../challenge_screen.dart';
import 'countdown_ring.dart';
import 'poem_composer.dart';
import 'submission_status_panel.dart';

/// 開催中の画面。カウントダウン、入力欄（投稿後は自分の句）、投稿状況。
class ChallengeActiveView extends ConsumerWidget {
  const ChallengeActiveView({super.key, required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final myId = ref.watch(currentUserIdProvider);
    final room = ref.watch(roomProvider(challenge.roomId)).value;
    // イベント中に見えるのは自分の句だけ
    final myPoem = (ref.watch(poemsProvider(challenge.id)).value ?? const [])
        .where((poem) => poem.author.id == myId)
        .firstOrNull;
    // キーボードが出ているときは円を小さくして、入力欄を見えるようにする
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Column(
      children: [
        ChallengeTopBar(title: room?.name ?? ''),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.xl,
              AppSpace.sm,
              AppSpace.xl,
              AppSpace.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '強制ここで一句！',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${challenge.triggeredBy.displayName}さんが発動しました',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpace.xl),
                Center(
                  child: AnimatedSwitcher(
                    duration: AppDurations.normal,
                    child: CountdownRing(
                      key: ValueKey(keyboardOpen),
                      challenge: challenge,
                      size: keyboardOpen ? 120 : 216,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                AnimatedSwitcher(
                  duration: AppDurations.normal,
                  child: myPoem == null
                      ? PoemComposer(challengeId: challenge.id)
                      : _SubmittedCard(poem: myPoem),
                ),
                const SizedBox(height: AppSpace.xl),
                SubmissionStatusPanel(challenge: challenge),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SubmittedCard extends StatelessWidget {
  const _SubmittedCard({required this.poem});

  final Poem poem;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 18, color: palette.text),
              const SizedBox(width: 6),
              Text('投稿しました', style: textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          SenryuText(lines: poem.lines),
          const SizedBox(height: AppSpace.md),
          Text('結果発表まで、ほかの人の句はひみつです。', style: textTheme.bodySmall),
        ],
      ),
    );
  }
}
