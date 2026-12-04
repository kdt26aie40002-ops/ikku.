import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_notifications_stub.dart'
    if (dart.library.js_interop) 'browser_notifications_web.dart';

enum BrowserNotificationPermission {
  /// このブラウザ（環境）では使えない。
  unsupported,

  /// まだ許可を求めていない。
  notAsked,
  granted,
  denied,
}

/// ブラウザの通知（OS の通知欄に出るもの）。サーバーは使わず、開いているページから出す。
abstract interface class BrowserNotifications {
  BrowserNotificationPermission get permission;

  /// 許可を求める。ボタンを押したときなど、利用者の操作から呼ぶ必要がある。
  Future<BrowserNotificationPermission> requestPermission();

  /// このページを見ているか（ほかのウィンドウを操作中なら false）。
  bool get isAppFocused;

  /// 通知を出す。[tag] が同じ通知は置き換わる。
  void show({
    required String title,
    required String body,
    required String tag,
    required void Function() onTap,
  });
}

final browserNotificationsProvider = Provider<BrowserNotifications>(
  (ref) => createBrowserNotifications(),
);

/// 通知の許可状態。許可を求めたら画面に反映する。
final notificationPermissionProvider =
    NotifierProvider<NotificationPermissionNotifier, BrowserNotificationPermission>(
      NotificationPermissionNotifier.new,
    );

class NotificationPermissionNotifier
    extends Notifier<BrowserNotificationPermission> {
  @override
  BrowserNotificationPermission build() =>
      ref.watch(browserNotificationsProvider).permission;

  Future<BrowserNotificationPermission> request() async {
    final result = await ref
        .read(browserNotificationsProvider)
        .requestPermission();
    if (ref.mounted) state = result;
    return result;
  }
}
