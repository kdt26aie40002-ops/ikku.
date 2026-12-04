import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/message.dart';
import '../../../data/models/reaction.dart';
import '../../../data/providers.dart';
import '../../../shared/reactions.dart';
import 'message_actions_sheet.dart';

/// 吹き出し1つ。自分のメッセージは右・黒、ほかの人は左・白。長押しで返信とリアクション。
class MessageBubble extends ConsumerWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.showSender,
    required this.onReply,
  });

  final Message message;
  final bool isMine;

  /// 名前とプロフィール画像を出すか（同じ人が続けて話したときは省く）。
  final bool showSender;
  final VoidCallback onReply;

  Future<void> _toggleReaction(
    BuildContext context,
    WidgetRef ref,
    ReactionKind kind,
  ) async {
    try {
      await ref
          .read(chatRepositoryProvider)
          .toggleMessageReaction(messageId: message.id, kind: kind);
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  void _showActions(BuildContext context, WidgetRef ref) {
    showMessageActions(
      context,
      message: message,
      onReact: (kind) => _toggleReaction(context, ref, kind),
      onReply: onReply,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.68;
    final time = Text(
      formatClock(message.createdAt),
      style: TextStyle(fontSize: 10.5, color: palette.textTertiary),
    );
    final bubble = Pressable(
      pressedScale: 0.98,
      onLongPress: () => _showActions(context, ref),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMine ? palette.primary : palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: isMine ? null : Border.all(color: palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.replyTo != null)
                _ReplyQuote(reply: message.replyTo!, onDark: isMine),
              Text(
                message.body,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: isMine ? palette.onPrimary : palette.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final reactions = message.reactions.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: ReactionChips(
              summary: message.reactions,
              onToggle: (kind) => _toggleReaction(context, ref, kind),
            ),
          );

    if (isMine) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [time, const SizedBox(width: 6), Flexible(child: bubble)],
                ),
                ?reactions,
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 36,
          child: showSender
              ? UserAvatar(
                  name: message.sender.displayName,
                  imageUrl: message.sender.avatarUrl,
                  size: 34,
                )
              : null,
        ),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showSender)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: Text(
                    message.sender.displayName,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [Flexible(child: bubble), const SizedBox(width: 6), time],
              ),
              ?reactions,
            ],
          ),
        ),
      ],
    );
  }
}

/// 返信先の引用。
class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({required this.reply, required this.onDark});

  final MessageReplyPreview reply;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final barColor = onDark
        ? palette.onPrimary.withValues(alpha: 0.5)
        : palette.textTertiary;
    final textColor = onDark
        ? palette.onPrimary.withValues(alpha: 0.75)
        : palette.textSecondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(0, 6, 10, 6),
      decoration: BoxDecoration(
        color: onDark
            ? palette.onPrimary.withValues(alpha: 0.12)
            : palette.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              margin: const EdgeInsets.only(left: 6, right: 8),
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    reply.senderName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    reply.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: textColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
