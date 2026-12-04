import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/pressable.dart';
import '../data/models/reaction.dart';

/// 5種類のリアクションを並べる（川柳カード用）。押すと付ける／取り消す。
class ReactionBar extends StatelessWidget {
  const ReactionBar({super.key, required this.summary, required this.onToggle});

  final ReactionSummary summary;
  final ValueChanged<ReactionKind> onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final kind in ReactionKind.values)
          ReactionChip(
            kind: kind,
            count: summary.countOf(kind),
            selected: summary.isMine(kind),
            onTap: () => onToggle(kind),
          ),
      ],
    );
  }
}

/// 付いているリアクションだけを小さく並べる（メッセージ用）。
class ReactionChips extends StatelessWidget {
  const ReactionChips({
    super.key,
    required this.summary,
    required this.onToggle,
  });

  final ReactionSummary summary;
  final ValueChanged<ReactionKind> onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final kind in ReactionKind.values)
          if (summary.countOf(kind) > 0)
            ReactionChip(
              kind: kind,
              count: summary.countOf(kind),
              selected: summary.isMine(kind),
              compact: true,
              onTap: () => onToggle(kind),
            ),
      ],
    );
  }
}

class ReactionChip extends StatelessWidget {
  const ReactionChip({
    super.key,
    required this.kind,
    required this.count,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final ReactionKind kind;
  final int count;

  /// 自分が付けているか。
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: kind.label,
      child: Semantics(
        label: '${kind.label} $count件${selected ? '（自分も付けています）' : ''}',
        selected: selected,
        child: Pressable(
          pressedScale: 0.9,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: AppDurations.fast,
            height: compact ? 26 : 32,
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
            decoration: BoxDecoration(
              color: selected
                  ? palette.primary.withValues(alpha: palette.isDark ? 0.18 : 0.08)
                  : palette.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? palette.primary : Colors.transparent,
              ),
            ),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(kind.emoji, style: TextStyle(fontSize: compact ? 12 : 15)),
                  if (count > 0) ...[
                    const SizedBox(width: 4),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: compact ? 11 : 13,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
