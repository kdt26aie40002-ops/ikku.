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

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // ログインできたら、ルーターが元の画面（またはホーム）へ移す
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text);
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
      subtitle: '友達と、突然、五・七・五。',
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
                label: 'パスワード',
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: Validators.password,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ErrorText(_error!),
              const SizedBox(height: AppSpace.xl),
              AppButton(label: 'ログイン', loading: _loading, onPressed: _submit),
              const SizedBox(height: AppSpace.md),
              AppButton(
                label: 'アカウントをつくる',
                variant: AppButtonVariant.outline,
                onPressed: () => context.go(
                  Uri(
                    path: AppRoutes.signUp,
                    queryParameters: from == null ? null : {'from': from},
                  ).toString(),
                ),
              ),
              if (usesMockData) ...[
                const SizedBox(height: AppSpace.xl),
                Text(
                  'いまは仮データで動いています。メールアドレスと8文字以上のパスワードを入れると、'
                  'サンプルのユーザー「ゆう」としてログインできます。',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
