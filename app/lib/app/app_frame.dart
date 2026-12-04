import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// PC のブラウザなど横に広い画面では、スマホ幅に収めて中央に表示する。
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  final Widget child;

  static const maxWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth + 40) return child;
    return ColoredBox(
      color: AppColors.frame,
      child: Center(
        child: Container(
          width: maxWidth,
          height: media.size.height,
          decoration: const BoxDecoration(
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 40)],
          ),
          child: ClipRect(
            child: MediaQuery(
              data: media.copyWith(size: Size(maxWidth, media.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
