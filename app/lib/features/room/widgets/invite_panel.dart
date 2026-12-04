import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/models/room.dart';
import '../../../data/providers.dart';

/// 友達を招待するシート。
Future<void> showInviteSheet(
  BuildContext context, {
  required String roomId,
  required String roomName,
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      final textTheme = Theme.of(sheetContext).textTheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('友達を招待', style: textTheme.titleLarge),
          const SizedBox(height: AppSpace.xs),
          Text(
            'コードかリンクを送ると「$roomName」に参加できます。',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpace.xl),
          InvitePanel(roomId: roomId, roomName: roomName),
        ],
      );
    },
  );
}

/// 招待コードの表示と、コピー・共有ボタン。
class InvitePanel extends ConsumerStatefulWidget {
  const InvitePanel({super.key, required this.roomId, required this.roomName});

  final String roomId;
  final String roomName;

  @override
  ConsumerState<InvitePanel> createState() => _InvitePanelState();
}

class _InvitePanelState extends ConsumerState<InvitePanel> {
  late Future<Invitation> _invitation = _load();

  Future<Invitation> _load() =>
      ref.read(roomRepositoryProvider).fetchInvitation(widget.roomId);

  String _inviteText(Invitation invitation) {
    final link = AppConfig.inviteLinkFor(invitation.code);
    return [
      '「一句。」のルーム「${widget.roomName}」に招待されました！',
      '招待コード：${invitation.displayCode}',
      ?link,
    ].join('\n');
  }

  Future<void> _copy(Invitation invitation) async {
    await Clipboard.setData(ClipboardData(text: _inviteText(invitation)));
    if (mounted) showMessage(context, '招待メッセージをコピーしました');
  }

  Future<void> _share(BuildContext buttonContext, Invitation invitation) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: _inviteText(invitation),
          subject: '「一句。」への招待',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
          // 共有に対応していないブラウザでは、メールではなくコピーで代わりにする
          mailToFallbackEnabled: false,
        ),
      );
    } on Exception {
      await _copy(invitation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return FutureBuilder<Invitation>(
      future: _invitation,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(
            error: snapshot.error!,
            onRetry: () => setState(() => _invitation = _load()),
          );
        }
        final invitation = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: invitation == null
                  ? const LoadingView()
                  : SelectableText(
                      invitation.displayCode,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                        color: palette.text,
                        fontFeatures: tabularFigures,
                      ),
                    ),
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'コピー',
                    icon: Icons.copy_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: invitation == null
                        ? null
                        : () => _copy(invitation),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Builder(
                    builder: (buttonContext) => AppButton(
                      label: '共有する',
                      icon: Icons.ios_share_rounded,
                      onPressed: invitation == null
                          ? null
                          : () => _share(buttonContext, invitation),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
