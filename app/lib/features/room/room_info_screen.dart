import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/avatars.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/image_picker_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/room.dart';
import '../../data/providers.dart';
import 'widgets/invite_panel.dart';

/// ルーム情報。招待、メンバー一覧、退出・削除。オーナーは名前とアイコンを変えられる。
class RoomInfoScreen extends ConsumerWidget {
  const RoomInfoScreen({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider(roomId));
    return Scaffold(
      appBar: AppBar(title: const Text('ルーム情報')),
      body: switch (room) {
        AsyncData(value: final room?) => _RoomInfoBody(room: room),
        AsyncData() => const Center(
          child: EmptyState(
            icon: Icons.meeting_room_outlined,
            title: 'ルームが見つかりません',
            message: '退出したか、削除された可能性があります。',
          ),
        ),
        AsyncError(:final error) => ErrorView(error: error),
        _ => const LoadingView(),
      },
    );
  }
}

class _RoomInfoBody extends ConsumerWidget {
  const _RoomInfoBody({required this.room});

  final Room room;

  Future<void> _changeIcon(
    BuildContext context,
    WidgetRef ref,
    Uint8List bytes,
  ) async {
    try {
      await ref.read(roomRepositoryProvider).updateRoom(room.id, iconBytes: bytes);
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'ルームを退出しますか？',
      message: 'このルームの一句やメッセージは見られなくなります。',
      confirmLabel: '退出する',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(roomRepositoryProvider).leaveRoom(room.id);
      if (!context.mounted) return;
      context.go(AppRoutes.home);
      showMessage(context, '「${room.name}」から退出しました');
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'ルームを削除しますか？',
      message: '全員の一句とメッセージが完全に消えます。この操作は取り消せません。',
      confirmLabel: '削除する',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(roomRepositoryProvider).deleteRoom(room.id);
      if (!context.mounted) return;
      context.go(AppRoutes.home);
      showMessage(context, '「${room.name}」を削除しました');
    } catch (error) {
      if (context.mounted) showMessage(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final myId = ref.watch(currentUserIdProvider);
    final isOwner = room.ownerId == myId;
    final members = ref.watch(roomMembersProvider(room.id)).value ?? const [];
    final icon = RoomIcon(name: room.name, imageUrl: room.iconUrl, size: 88);
    const sectionPadding = EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.sm,
        AppSpace.page,
        AppSpace.xxl,
      ),
      children: [
        Center(
          child: isOwner
              ? ImagePickerButton(
                  size: 88,
                  shape: ImageShape.rounded,
                  placeholder: icon,
                  onPicked: (bytes) => _changeIcon(context, ref, bytes),
                )
              : icon,
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                room.name,
                style: textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            if (isOwner)
              IconButton(
                tooltip: 'ルーム名を変更',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _showRenameSheet(context, room),
              ),
          ],
        ),
        const SectionHeader(title: '招待', padding: sectionPadding),
        InvitePanel(roomId: room.id, roomName: room.name),
        SectionHeader(
          title: 'メンバー',
          trailing: '${members.length}人',
          padding: sectionPadding,
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, member) in members.indexed) ...[
                if (index > 0) const Divider(indent: 68),
                _MemberTile(member: member, isMe: member.user.id == myId),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppButton(
          label: 'ルームを退出',
          variant: AppButtonVariant.outline,
          onPressed: () => _leave(context, ref),
        ),
        if (isOwner) ...[
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: 'ルームを削除',
            variant: AppButtonVariant.danger,
            onPressed: () => _delete(context, ref),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            'オーナーが退出すると、いちばん前から参加しているメンバーがオーナーになります。',
            style: textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.isMe});

  final RoomMember member;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
      child: Row(
        children: [
          UserAvatar(
            name: member.user.displayName,
            imageUrl: member.user.avatarUrl,
            size: 40,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              isMe ? '${member.user.displayName}（あなた）' : member.user.displayName,
              style: textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (member.isOwner)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('オーナー', style: textTheme.labelSmall),
            ),
        ],
      ),
    );
  }
}

Future<void> _showRenameSheet(BuildContext context, Room room) {
  return showAppSheet<void>(
    context,
    builder: (_) => _RenameRoomForm(room: room),
  );
}

class _RenameRoomForm extends ConsumerStatefulWidget {
  const _RenameRoomForm({required this.room});

  final Room room;

  @override
  ConsumerState<_RenameRoomForm> createState() => _RenameRoomFormState();
}

class _RenameRoomFormState extends ConsumerState<_RenameRoomForm> {
  late final _name = TextEditingController(text: widget.room.name);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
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
      await ref.read(roomRepositoryProvider).updateRoom(widget.room.id, name: _name.text);
      if (mounted) Navigator.of(context).pop();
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
        Text('ルーム名を変更', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpace.xl),
        AppTextField(
          controller: _name,
          autofocus: true,
          maxLength: Validators.roomNameMaxLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: AppSpace.xl),
        AppButton(label: '保存する', loading: _saving, onPressed: _save),
      ],
    );
  }
}
