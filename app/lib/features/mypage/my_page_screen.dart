import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/avatars.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/section_header.dart';
import '../../data/providers.dart';
import '../room/current_room.dart';
import '../settings/settings_menu.dart';

/// マイページ。プロフィール、参加中のルーム、設定。
class MyPageScreen extends ConsumerWidget {
  const MyPageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final rooms = ref.watch(myRoomsProvider).value ?? const [];
    const sectionPadding = EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.lg,
            AppSpace.page,
            AppSpace.xxl,
          ),
          children: [
            Text('マイページ', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpace.lg),
            AppCard(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                children: [
                  UserAvatar(
                    name: user?.displayName ?? '',
                    imageUrl: user?.avatarUrl,
                    size: 88,
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(user?.displayName ?? '', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpace.lg),
                  AppButton(
                    label: 'プロフィールを編集',
                    variant: AppButtonVariant.secondary,
                    compact: true,
                    expanded: false,
                    onPressed: () => context.push(AppRoutes.editProfile),
                  ),
                ],
              ),
            ),
            SectionHeader(
              title: '参加中のルーム',
              trailing: '${rooms.length}',
              padding: sectionPadding,
            ),
            if (rooms.isEmpty)
              AppCard(
                child: Text('まだルームに参加していません', style: textTheme.bodySmall),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, summary) in rooms.indexed) ...[
                      if (index > 0) const Divider(indent: 68),
                      Pressable(
                        pressedScale: 0.99,
                        onTap: () => openRoom(context, ref, summary.room.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.lg,
                            vertical: AppSpace.md,
                          ),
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
                              Text(
                                '${summary.memberCount}人',
                                style: textTheme.bodySmall,
                              ),
                              const SizedBox(width: AppSpace.xs),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: palette.textTertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SectionHeader(title: '設定', padding: sectionPadding),
            const SettingsMenu(),
          ],
        ),
      ),
    );
  }
}
