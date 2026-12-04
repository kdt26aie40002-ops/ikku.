import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/notifications/browser_notifications.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/utils/server_clock.dart';
import '../core/widgets/pressable.dart';
import '../core/widgets/pulsing_dot.dart';
import '../data/models/notification_settings.dart';
import '../data/models/room.dart';
import '../data/providers.dart';
import '../features/notifications/notice_rules.dart';
import 'router.dart';

/// どの画面にいても、「強制ここで一句！」の発動や新着メッセージを上から知らせる。
///
/// 許可されていれば、ほかのウィンドウを見ているときはブラウザの通知も出す。
class NotificationHost extends ConsumerStatefulWidget {
  const NotificationHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends ConsumerState<NotificationHost> {
  static const _visibleFor = Duration(seconds: 6);

  List<RoomSummary>? _baseline;
  String? _baselineUserId;
  AppNotice? _notice;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      myRoomsProvider,
      (_, next) => _onRoomsChanged(next.value),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _onRoomsChanged(List<RoomSummary>? rooms) {
    final myId = ref.read(currentUserIdProvider);
    if (rooms == null || myId == null) {
      _baseline = null;
      return;
    }
    final before = _baseline;
    _baseline = rooms;
    // ログインした直後（またはユーザーが変わった直後）は、比べる相手がいない
    if (before == null || _baselineUserId != myId) {
      _baselineUserId = myId;
      return;
    }
    final notices = detectNotices(
      before: before,
      after: rooms,
      myUserId: myId,
      now: ref.read(serverClockProvider).now(),
    );
    for (final notice in notices) {
      _deliver(notice);
    }
  }

  void _deliver(AppNotice notice) {
    final settings =
        ref.read(notificationSettingsProvider).value ??
        const NotificationSettings();
    final enabled = switch (notice.kind) {
      NoticeKind.challenge => settings.challenge,
      NoticeKind.message => settings.messages,
    };
    if (!enabled) return;
    // その画面をもう見ているなら知らせない
    final location = ref
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;
    if (location == notice.location) return;

    _hideTimer?.cancel();
    setState(() => _notice = notice);
    _hideTimer = Timer(_visibleFor, _dismiss);

    final browser = ref.read(browserNotificationsProvider);
    if (!browser.isAppFocused) {
      browser.show(
        title: notice.title,
        body: notice.body,
        tag: notice.tag,
        onTap: () => _open(notice),
      );
    }
  }

  void _dismiss() {
    _hideTimer?.cancel();
    if (mounted) setState(() => _notice = null);
  }

  void _open(AppNotice notice) {
    _dismiss();
    ref.read(routerProvider).push(notice.location);
  }

  @override
  Widget build(BuildContext context) {
    // 通知設定を読み込んでおく（届いた瞬間に設定を確かめるため）
    ref.watch(notificationSettingsProvider);
    final notice = _notice;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm,
                AppSpace.md,
                0,
              ),
              child: AnimatedSwitcher(
                duration: AppDurations.normal,
                transitionBuilder: (child, animation) => SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -1.3),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: notice == null
                    ? const SizedBox(key: ValueKey('none'), width: double.infinity)
                    : _NoticeBanner(
                        key: ValueKey(notice),
                        notice: notice,
                        onTap: () => _open(notice),
                        onClose: _dismiss,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    super.key,
    required this.notice,
    required this.onTap,
    required this.onClose,
  });

  final AppNotice notice;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isChallenge = notice.kind == NoticeKind.challenge;
    final foreground = isChallenge ? AppColors.white : AppColors.textPrimary;
    final secondary = isChallenge
        ? AppColors.eventTextSecondary
        : AppColors.textSecondary;
    return Semantics(
      liveRegion: true,
      child: Material(
        type: MaterialType.transparency,
        child: Pressable(
          onTap: onTap,
          pressedScale: 0.98,
          child: Container(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.xs, AppSpace.md),
            decoration: BoxDecoration(
              color: isChallenge ? AppColors.eventBackground : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: isChallenge ? null : Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                if (isChallenge)
                  const PulsingDot()
                else
                  Icon(Icons.chat_bubble_rounded, size: 18, color: foreground),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        notice.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notice.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: secondary, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
                // このお知らせは Navigator の外にあるので、Overlay が必要な
                // ツールチップ付きの IconButton は使えない
                Pressable(
                  onTap: onClose,
                  semanticLabel: '閉じる',
                  child: SizedBox.square(
                    dimension: 40,
                    child: Icon(Icons.close_rounded, size: 18, color: secondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
