import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../data/providers.dart';

/// 「ルーム」タブで表示中のルーム。未選択なら、いちばん最近動きがあったルームを出す。
final currentRoomIdProvider = NotifierProvider<CurrentRoomIdNotifier, String?>(
  CurrentRoomIdNotifier.new,
);

class CurrentRoomIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    // ログインし直したら選択をリセットする
    ref.watch(currentUserIdProvider);
    return null;
  }

  void select(String roomId) => state = roomId;
}

/// 「ルーム」タブに切り替えて、指定したルームを開く。
void openRoom(BuildContext context, WidgetRef ref, String roomId) {
  ref.read(currentRoomIdProvider.notifier).select(roomId);
  context.go(AppRoutes.room);
}
