import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/feedback.dart';
import 'widgets/profile_form.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('プロフィール編集')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          ProfileForm(
            submitLabel: '保存する',
            onSaved: () {
              showMessage(context, 'プロフィールを保存しました');
              context.pop();
            },
          ),
        ],
      ),
    );
  }
}
