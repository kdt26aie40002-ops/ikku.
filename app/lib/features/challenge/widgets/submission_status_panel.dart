import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatars.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/room.dart';
import '../../../data/providers.dart';

/// 誰が投稿済みか。投稿内容は締め切りまで見せない。
class SubmissionStatusPanel extends ConsumerWidget {
  const SubmissionStatusPanel({super.key, required this.challenge});

  final Challenge challenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final members =
        ref.watch(roomMembersProvider(challenge.roomId)).value ?? const [];
    final submitted = {
      for (final submission
          in ref.watch(submissionsProvider(challenge.id)).value ?? const [])
        submission.userId,
    };
    final done = members.where((m) => submitted.contains(m.user.id)).length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('投稿状況', style: textTheme.titleSmall)),
              Text(
                '$done / ${members.length}人が投稿',
                style: textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: AppSpace.md,
            children: [
              for (final member in members)
                _MemberStatus(
                  member: member,
                  submitted: submitted.contains(member.user.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemberStatus extends StatelessWidget {
  const _MemberStatus({required this.member, required this.submitted});

  final RoomMember member;
  final bool submitted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: '${member.user.displayName} ${submitted ? '投稿済み' : 'まだ'}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: 52,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedOpacity(
                    opacity: submitted ? 1 : 0.35,
                    duration: AppDurations.normal,
                    child: UserAvatar(
                      name: member.user.displayName,
                      imageUrl: member.user.avatarUrl,
                      size: 40,
                    ),
                  ),
                  if (submitted)
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: palette.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.surface, width: 2),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 11,
                          color: palette.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                member.user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: palette.text),
              ),
              Text(
                submitted ? '投稿済み' : 'まだ',
                style: TextStyle(
                  fontSize: 10,
                  color: submitted ? palette.textSecondary : palette.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
