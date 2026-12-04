import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/poem.dart';
import '../../../data/providers.dart';

/// 川柳の入力欄（上の句・中の句・下の句）と投稿ボタン。
///
/// 五・七・五を基本にしつつ、自由な表現を優先して音数の制限はしない。
class PoemComposer extends ConsumerStatefulWidget {
  const PoemComposer({super.key, required this.challengeId});

  final String challengeId;

  @override
  ConsumerState<PoemComposer> createState() => _PoemComposerState();
}

class _PoemComposerState extends ConsumerState<PoemComposer> {
  static const _hints = ['上の句（五）', '中の句（七）', '下の句（五）'];

  final _controllers = [
    for (var i = 0; i < Poem.lineCount; i++) TextEditingController(),
  ];
  final _focusNodes = [for (var i = 0; i < Poem.lineCount; i++) FocusNode()];
  late final _anyText = Listenable.merge(_controllers);
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _hasText => _controllers.any((c) => c.text.trim().isNotEmpty);

  Future<void> _submit() async {
    final lines = [for (final c in _controllers) c.text];
    final error = Poem.validate(lines);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(challengeRepositoryProvider)
          .submitPoem(challengeId: widget.challengeId, lines: lines);
      HapticFeedback.lightImpact();
      // 投稿が反映されると、この入力欄は「投稿しました」の表示に置き換わる
    } catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = errorMessageOf(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < Poem.lineCount; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppTextField(
              controller: _controllers[i],
              focusNode: _focusNodes[i],
              hintText: _hints[i],
              maxLength: Poem.maxLineLength,
              enabled: !_sending,
              textAlign: TextAlign.center,
              textInputAction: i < Poem.lineCount - 1
                  ? TextInputAction.next
                  : TextInputAction.done,
              onSubmitted: (_) => i < Poem.lineCount - 1
                  ? _focusNodes[i + 1].requestFocus()
                  : _submit(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.sm),
        ListenableBuilder(
          listenable: _anyText,
          builder: (context, _) => AppButton(
            label: '投稿する',
            loading: _sending,
            onPressed: _hasText ? _submit : null,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          '投稿は1回だけ。\n時間切れと同時に、みんなの句が公開されます。',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
