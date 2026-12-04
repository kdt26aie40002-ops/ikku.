import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../data/models/message.dart';
import 'message_bubble.dart';

/// メッセージ履歴。新しいものが下。日付が変わるところに区切りを入れる。
class MessageList extends StatelessWidget {
  const MessageList({
    super.key,
    required this.messages,
    required this.myUserId,
    required this.onReply,
  });

  /// 古い順。
  final List<Message> messages;
  final String? myUserId;
  final ValueChanged<Message> onReply;

  /// 同じ人の続けての発言は、この時間以内ならまとめて名前を省く。
  static const _groupGap = Duration(minutes: 5);

  List<_Entry> _buildEntries() {
    final entries = <_Entry>[];
    Message? previous;
    for (final message in messages) {
      final newDay =
          previous == null ||
          !isSameDay(previous.createdAt.toLocal(), message.createdAt.toLocal());
      if (newDay) entries.add(_DateEntry(message.createdAt));
      final groupStart =
          previous == null ||
          newDay ||
          previous.sender.id != message.sender.id ||
          message.createdAt.difference(previous.createdAt) > _groupGap;
      entries.add(
        _MessageEntry(
          message,
          isMine: message.sender.id == myUserId,
          groupStart: groupStart,
        ),
      );
      previous = message;
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries();
    // 下から積み上げる（最新が画面の下に来る）
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        return switch (entries[entries.length - 1 - index]) {
          _DateEntry(:final date) => _DateSeparator(date: date),
          _MessageEntry(:final message, :final isMine, :final groupStart) =>
            Padding(
              padding: EdgeInsets.only(top: groupStart ? AppSpace.md : 3),
              child: MessageBubble(
                message: message,
                isMine: isMine,
                showSender: groupStart && !isMine,
                onReply: () => onReply(message),
              ),
            ),
        };
      },
    );
  }
}

sealed class _Entry {
  const _Entry();
}

final class _DateEntry extends _Entry {
  const _DateEntry(this.date);

  final DateTime date;
}

final class _MessageEntry extends _Entry {
  const _MessageEntry(
    this.message, {
    required this.isMine,
    required this.groupStart,
  });

  final Message message;
  final bool isMine;
  final bool groupStart;
}

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg, bottom: AppSpace.xs),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            formatMonthDay(date),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
