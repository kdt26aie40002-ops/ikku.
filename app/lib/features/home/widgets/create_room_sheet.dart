import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/image_picker_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/room.dart';
import '../../../data/providers.dart';

/// ルーム作成シート。作成したルームを返す（やめたら null）。
Future<Room?> showCreateRoomSheet(BuildContext context) =>
    showAppSheet<Room>(context, builder: (_) => const _CreateRoomForm());

class _CreateRoomForm extends ConsumerStatefulWidget {
  const _CreateRoomForm();

  @override
  ConsumerState<_CreateRoomForm> createState() => _CreateRoomFormState();
}

class _CreateRoomFormState extends ConsumerState<_CreateRoomForm> {
  final _name = TextEditingController();
  Uint8List? _icon;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = Validators.roomName(_name.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final room = await ref
          .read(roomRepositoryProvider)
          .createRoom(name: _name.text, iconBytes: _icon);
      if (mounted) Navigator.of(context).pop(room);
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
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('ルームをつくる', style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.xs),
        Text('ルームの中は、招待した友達だけが見られます。', style: textTheme.bodySmall),
        const SizedBox(height: AppSpace.xl),
        Center(
          child: ImagePickerButton(
            size: 80,
            shape: ImageShape.rounded,
            bytes: _icon,
            placeholder: RoomIcon(name: _name.text, size: 80),
            onPicked: (bytes) => setState(() => _icon = bytes),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        AppTextField(
          controller: _name,
          label: 'ルーム名',
          hintText: '例：ゼミの民',
          maxLength: Validators.roomNameMaxLength,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.xl),
        AppButton(
          label: 'つくる',
          loading: _saving,
          onPressed: _name.text.trim().isEmpty ? null : _submit,
        ),
      ],
    );
  }
}
