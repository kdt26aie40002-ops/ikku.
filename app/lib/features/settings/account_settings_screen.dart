import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/state_views.dart';
import '../../data/providers.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final email = ref.watch(authRepositoryProvider).currentEmail;
    return Scaffold(
      appBar: AppBar(title: const Text('アカウント設定')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _InfoRow(label: 'メールアドレス', value: email ?? '-'),
                const Divider(indent: AppSpace.lg),
                _InfoRow(
                  label: 'ユーザーID',
                  value: user?.id ?? '-',
                  onTap: user == null
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: user.id));
                          showMessage(context, 'ユーザーIDをコピーしました');
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          AppButton(
            label: 'パスワードを変更',
            variant: AppButtonVariant.secondary,
            onPressed: () => showAppSheet<void>(
              context,
              builder: (_) => const _ChangePasswordForm(),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Pressable(
      pressedScale: 0.99,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 14),
        child: Row(
          children: [
            Text(label, style: textTheme.bodyMedium),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() =>
      _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = Validators.password(_password.text) ??
        (_password.text == _confirmation.text ? null : '確認用のパスワードが一致しません');
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      showMessage(context, 'パスワードを変更しました');
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessageOf(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('パスワードを変更', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpace.xl),
        AppTextField(
          controller: _password,
          label: '新しいパスワード（8文字以上）',
          obscureText: true,
          autofocus: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpace.lg),
        AppTextField(
          controller: _confirmation,
          label: '確認のため、もう一度',
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.xl),
        AppButton(label: '変更する', loading: _saving, onPressed: _save),
      ],
    );
  }
}
