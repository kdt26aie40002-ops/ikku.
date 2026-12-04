import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/router/routes.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/state_views.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'ページが見つかりません',
            message: 'URL が正しいか確かめてください。',
            action: AppButton(
              label: 'ホームへ',
              expanded: false,
              onPressed: () => context.go(AppRoutes.home),
            ),
          ),
        ),
      ),
    );
  }
}
