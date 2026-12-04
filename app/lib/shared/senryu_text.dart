import 'package:material_ui/material_ui.dart';

import '../core/theme/app_palette.dart';

/// 川柳を3行で表示する。行ごとに少しずつ字下げして、句の流れが見えるようにする。
class SenryuText extends StatelessWidget {
  const SenryuText({super.key, required this.lines, this.fontSize = 19});

  final List<String> lines;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final line in lines)
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.7,
      letterSpacing: fontSize * 0.06,
      color: context.palette.text,
    );
    return Semantics(
      label: visible.join('、'),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, line) in visible.indexed)
              Padding(
                padding: EdgeInsets.only(left: index * fontSize * 1.2),
                child: Text(line, style: style),
              ),
          ],
        ),
      ),
    );
  }
}
