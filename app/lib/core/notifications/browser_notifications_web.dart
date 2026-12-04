import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'browser_notifications.dart';

BrowserNotifications createBrowserNotifications() => _WebBrowserNotifications();

class _WebBrowserNotifications implements BrowserNotifications {
  bool get _supported => globalContext.has('Notification');

  @override
  BrowserNotificationPermission get permission {
    if (!_supported) return BrowserNotificationPermission.unsupported;
    return switch (web.Notification.permission) {
      'granted' => BrowserNotificationPermission.granted,
      'denied' => BrowserNotificationPermission.denied,
      _ => BrowserNotificationPermission.notAsked,
    };
  }

  @override
  Future<BrowserNotificationPermission> requestPermission() async {
    if (!_supported) return BrowserNotificationPermission.unsupported;
    try {
      await web.Notification.requestPermission().toDart;
    } catch (_) {
      // 許可を求められない状態（埋め込み表示など）。今の状態をそのまま返す
    }
    return permission;
  }

  @override
  bool get isAppFocused => web.document.hasFocus() && !web.document.hidden;

  @override
  void show({
    required String title,
    required String body,
    required String tag,
    required void Function() onTap,
  }) {
    if (permission != BrowserNotificationPermission.granted) return;
    try {
      final notification = web.Notification(
        title,
        web.NotificationOptions(body: body, tag: tag, icon: 'icons/Icon-192.png'),
      );
      notification.onclick = ((web.Event _) {
        web.window.focus();
        notification.close();
        onTap();
      }).toJS;
    } catch (_) {
      // Android 版 Chrome など、この方法の通知に対応していないブラウザもある。
      // その場合はアプリ内のお知らせだけになる。
    }
  }
}
