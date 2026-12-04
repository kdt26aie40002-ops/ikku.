import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/avatars.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/providers.dart';
import '../current_room.dart';

/// ルーム名を押したときに出る、ルームの切り替えシート。
Future<void> showRoomSwitcher(
  BuildContext context, {
  required String currentRoomId,
}) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final textTheme = Theme.of(context).textTheme;
        final rooms = ref.watch(myRoomsProvider).value ?? const [];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ルームを切り替え', style: textTheme.titleLarge),
            const SizedBox(height: AppSpace.md),
            for (final summary in rooms)
              Pressable(
                pressedScale: 0.99,
                onTap: () {
                  ref
                      .read(currentRoomIdProvider.notifier)
                      .select(summary.room.id);
                  Navigator.of(sheetContext).pop();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                  child: Row(
                    children: [
                      RoomIcon(
                        name: summary.room.name,
                        imageUrl: summary.room.iconUrl,
                        size: 40,
                      ),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          summary.room.name,
                          style: textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (summary.room.id == currentRoomId)
                        const Icon(Icons.check_rounded),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
