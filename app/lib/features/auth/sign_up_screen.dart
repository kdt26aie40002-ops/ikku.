import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/state_views.dart';
import '../../data/providers.dart';
import 'widgets/auth_scaffold.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // 登録できたら、ルーターがプロフィール設定へ移す
      await ref
          .read(authRepositoryProvider)
          .signUp(email: _email.text, password: _password.text);
    } catch (error) {
      if (mounted) setState(() => _error = errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    return AuthScaffold(
      subtitle: 'アカウントをつくって、友達のルームに参加しよう。',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _email,
                label: 'メールアドレス',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
              ),
              const SizedBox(height: AppSpace.lg),
              AppTextField(
                controller: _password,
                label: 'パスワード（8文字以上）',
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.password,
              ),
              const SizedBox(height: AppSpace.lg),
              AppTextField(
                controller: _confirmation,
                label: 'パスワード（確認）',
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) =>
                    value == _password.text ? null : 'パスワードが一致しません',
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ErrorText(_error!),
              const SizedBox(height: AppSpace.xl),
              AppButton(label: '登録する', loading: _loading, onPressed: _submit),
              const SizedBox(height: AppSpace.md),
              AppButton(
                label: 'ログインに戻る',
                variant: AppButtonVariant.outline,
                onPressed: () => context.go(
                  Uri(
                    path: AppRoutes.signIn,
                    queryParameters: from == null ? null : {'from': from},
                  ).toString(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
