import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/text_formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/room.dart';
import '../../../data/providers.dart';

/// 招待コード入力シート。参加したルームを返す（やめたら null）。
Future<Room?> showJoinRoomSheet(BuildContext context) {
  return showAppSheet<Room>(
    context,
    builder: (sheetContext) {
      final textTheme = Theme.of(sheetContext).textTheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('招待コードで参加', style: textTheme.titleLarge),
          const SizedBox(height: AppSpace.xs),
          Text('友達から届いた8文字のコードを入力してください。', style: textTheme.bodySmall),
          const SizedBox(height: AppSpace.xl),
          JoinRoomForm(
            autofocus: true,
            onJoined: (room) => Navigator.of(sheetContext).pop(room),
          ),
        ],
      );
    },
  );
}

/// 招待コードの入力欄と「参加する」ボタン。
class JoinRoomForm extends ConsumerStatefulWidget {
  const JoinRoomForm({
    super.key,
    required this.onJoined,
    this.initialCode,
    this.autofocus = false,
  });

  final ValueChanged<Room> onJoined;
  final String? initialCode;
  final bool autofocus;

  @override
  ConsumerState<JoinRoomForm> createState() => _JoinRoomFormState();
}

class _JoinRoomFormState extends ConsumerState<JoinRoomForm> {
  late final _code = TextEditingController(
    text: Invitation(roomId: '', code: Invitation.normalize(widget.initialCode ?? ''))
        .displayCode,
  );
  bool _joining = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool get _isComplete => Invitation.normalize(_code.text).length == 8;

  Future<void> _submit() async {
    if (!_isComplete) {
      setState(() => _error = '8文字のコードを入力してください');
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      final room = await ref.read(roomRepositoryProvider).joinByCode(_code.text);
      if (mounted) widget.onJoined(room);
    } catch (error) {
      if (mounted) setState(() => _error = errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _code,
          hintText: 'XXXX-XXXX',
          autofocus: widget.autofocus,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.done,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9-]')),
            LengthLimitingTextInputFormatter(9),
            const UpperCaseTextFormatter(),
          ],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.xl),
        AppButton(
          label: '参加する',
          loading: _joining,
          onPressed: _isComplete ? _submit : null,
        ),
      ],
    );
  }
}
