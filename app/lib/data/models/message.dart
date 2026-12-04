import 'package:flutter/foundation.dart';

import 'app_user.dart';
import 'reaction.dart';

/// メッセージの種類。初期バージョンはテキストのみ。
/// 画像・動画・音声はここに種類を足して拡張する。
enum MessageKind { text }

/// 返信先メッセージの要約（吹き出しの中に引用として出す）。
@immutable
class MessageReplyPreview {
  const MessageReplyPreview({
    required this.messageId,
    required this.senderName,
    required this.body,
  });

  final String messageId;
  final String senderName;
  final String body;
}

/// ルーム内のチャットメッセージ。
@immutable
class Message {
  const Message({
    required this.id,
    required this.roomId,
    required this.sender,
    required this.body,
    required this.createdAt,
    this.kind = MessageKind.text,
    this.replyTo,
    this.reactions = ReactionSummary.empty,
  });

  final String id;
  final String roomId;
  final AppUser sender;
  final MessageKind kind;
  final String body;
  final MessageReplyPreview? replyTo;
  final DateTime createdAt;
  final ReactionSummary reactions;

  static const maxLength = 1000;
}
