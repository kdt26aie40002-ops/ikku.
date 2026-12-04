import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/feedback.dart';
import '../room/current_room.dart';
import 'widgets/join_room_form.dart';

/// 招待リンク（/invite/コード）を開いたときの画面。
class JoinRoomScreen extends ConsumerWidget {
  const JoinRoomScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ルームに参加'),
        leading: IconButton(
          tooltip: '閉じる',
          icon: const Icon(Icons.close_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.page),
          children: [
            Text('招待されたルームに参加しよう', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpace.sm),
            Text('コードを確かめて「参加する」を押してください。', style: textTheme.bodySmall),
            const SizedBox(height: AppSpace.xl),
            JoinRoomForm(
              initialCode: initialCode,
              onJoined: (room) {
                openRoom(context, ref, room.id);
                showMessage(context, '「${room.name}」に参加しました');
              },
            ),
          ],
        ),
      ),
    );
  }
}
