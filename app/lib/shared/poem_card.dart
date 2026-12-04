import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors/app_exception.dart';
import '../core/theme/app_tokens.dart';
import '../core/utils/date_format.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/avatars.dart';
import '../core/widgets/feedback.dart';
import '../data/models/poem.dart';
import '../data/models/reaction.dart';
import '../data/providers.dart';
import 'reactions.dart';
import 'senryu_text.dart';

/// 川柳のカード。ルームのタイムラインと結果発表で使う。
class PoemCard extends ConsumerWidget {
  const PoemCard({super.key, required this.poem});

  final Poem poem;

  Future<void> _toggle(BuildContext context, WidgetRef ref, ReactionKind kind) async {
    try {
      await ref
          .read(challengeRepositoryProvider)
          .togglePoemReaction(poemId: poem.id, kind: kind);
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.page,
        AppSpace.page,
        AppSpace.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SenryuText(lines: poem.lines),
          const SizedBox(height: AppSpace.lg),
          Row(
            children: [
              UserAvatar(
                name: poem.author.displayName,
                imageUrl: poem.author.avatarUrl,
                size: 24,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  poem.author.displayName,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(formatClock(poem.createdAt), style: textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ReactionBar(
            summary: poem.reactions,
            onToggle: (kind) => _toggle(context, ref, kind),
          ),
        ],
      ),
    );
  }
}
