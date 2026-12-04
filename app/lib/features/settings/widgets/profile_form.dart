import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/image_picker_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/providers.dart';

/// プロフィール画像とユーザー名の入力。初回設定とプロフィール編集で共通。
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, required this.submitLabel, this.onSaved});

  final String submitLabel;
  final VoidCallback? onSaved;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  late final _name = TextEditingController(
    text: ref.read(currentUserProvider)?.displayName ?? '',
  );
  Uint8List? _avatar;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = Validators.displayName(_name.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(displayName: _name.text, avatarBytes: _avatar);
      if (!mounted) return;
      setState(() => _saving = false);
      widget.onSaved?.call();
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
    final user = ref.watch(currentUserProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ImagePickerButton(
            size: 96,
            bytes: _avatar,
            placeholder: UserAvatar(
              name: _name.text,
              imageUrl: user?.avatarUrl,
              size: 96,
            ),
            onPicked: (bytes) => setState(() => _avatar = bytes),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        AppTextField(
          controller: _name,
          label: 'ユーザー名',
          hintText: '例：ゆう',
          maxLength: Validators.displayNameMaxLength,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.nickname],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.xl),
        AppButton(
          label: widget.submitLabel,
          loading: _saving,
          onPressed: _name.text.trim().isEmpty ? null : _save,
        ),
      ],
    );
  }
}
