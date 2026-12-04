import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/state_views.dart';
import '../../data/providers.dart';
import 'current_room.dart';
import 'room_screen.dart';

/// 下部ナビゲーションの「ルーム」タブ。選んでいるルームを表示する。
class RoomTabScreen extends ConsumerWidget {
  const RoomTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(myRoomsProvider);
    final selectedId = ref.watch(currentRoomIdProvider);
    return switch (rooms) {
      AsyncData(:final value) when value.isEmpty => Scaffold(
        body: SafeArea(
          child: Center(
            child: EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'まだルームがありません',
              message: 'ホームからルームをつくるか、\n招待コードで参加しよう。',
              action: AppButton(
                label: 'ホームへ',
                expanded: false,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ),
          ),
        ),
      ),
      AsyncData(:final value) => () {
        final roomId = value.any((summary) => summary.room.id == selectedId)
            ? selectedId!
            : value.first.room.id;
        return RoomScreen(key: ValueKey(roomId), roomId: roomId);
      }(),
      AsyncError(:final error) => Scaffold(
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(myRoomsProvider),
        ),
      ),
      _ => const Scaffold(body: LoadingView()),
    };
  }
}
