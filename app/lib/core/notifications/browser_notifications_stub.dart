import 'browser_notifications.dart';

/// Web 以外では使えない（スマホアプリでは Phase 4 で FCM を使う）。
BrowserNotifications createBrowserNotifications() =>
    const _UnsupportedBrowserNotifications();

class _UnsupportedBrowserNotifications implements BrowserNotifications {
  const _UnsupportedBrowserNotifications();

  @override
  BrowserNotificationPermission get permission =>
      BrowserNotificationPermission.unsupported;

  @override
  Future<BrowserNotificationPermission> requestPermission() async => permission;

  @override
  bool get isAppFocused => true;

  @override
  void show({
    required String title,
    required String body,
    required String tag,
    required void Function() onTap,
  }) {}
}
