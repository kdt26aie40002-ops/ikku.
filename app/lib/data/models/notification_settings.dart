import 'package:flutter/foundation.dart';

/// 通知の受け取り設定。
@immutable
class NotificationSettings {
  const NotificationSettings({this.challenge = true, this.messages = true});

  /// 「強制ここで一句！」が発動されたとき。
  final bool challenge;

  /// チャットに新しいメッセージが届いたとき。
  final bool messages;

  NotificationSettings copyWith({bool? challenge, bool? messages}) {
    return NotificationSettings(
      challenge: challenge ?? this.challenge,
      messages: messages ?? this.messages,
    );
  }
}
