import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/message.dart';
import '../../../data/models/reaction.dart';

/// メッセージを長押ししたときのメニュー（リアクション・返信・コピー）。
Future<void> showMessageActions(
  BuildContext context, {
  required Message message,
  required ValueChanged<ReactionKind> onReact,
  required VoidCallback onReply,
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      final palette = sheetContext.palette;
      void close() => Navigator.of(sheetContext).pop();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final kind in ReactionKind.values)
                Pressable(
                  pressedScale: 0.9,
                  semanticLabel: kind.label,
                  onTap: () {
                    close();
                    HapticFeedback.selectionClick();
                    onReact(kind);
                  },
                  child: Container(
                    width: 58,
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                    decoration: BoxDecoration(
                      color: message.reactions.isMine(kind)
                          ? palette.surfaceMuted
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: ExcludeSemantics(
                      child: Column(
                        children: [
                          Text(kind.emoji, style: const TextStyle(fontSize: 26)),
                          const SizedBox(height: 2),
                          Text(
                            kind.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          const Divider(),
          _ActionRow(
            icon: Icons.reply_rounded,
            label: '返信する',
            onTap: () {
              close();
              onReply();
            },
          ),
          _ActionRow(
            icon: Icons.copy_rounded,
            label: 'コピー',
            onTap: () {
              Clipboard.setData(ClipboardData(text: message.body));
              close();
              showMessage(context, 'コピーしました');
            },
          ),
        ],
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      pressedScale: 0.99,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: context.palette.textSecondary),
            const SizedBox(width: AppSpace.lg),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
