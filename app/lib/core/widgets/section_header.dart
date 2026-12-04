import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// 「参加中のルーム」のような見出し。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpace.page,
      AppSpace.xl,
      AppSpace.page,
      AppSpace.md,
    ),
  });

  final String title;

  /// 右側に出す補足（件数など）。
  final String? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Text(title, style: textTheme.titleMedium)),
          if (trailing != null) Text(trailing!, style: textTheme.labelMedium),
        ],
      ),
    );
  }
}
