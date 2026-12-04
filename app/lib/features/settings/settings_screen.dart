import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import 'settings_menu.dart';

/// ホーム右上の歯車から開く設定画面。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: const [SettingsMenu(includeProfile: true)],
      ),
    );
  }
}
