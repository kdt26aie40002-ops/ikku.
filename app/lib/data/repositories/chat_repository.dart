import '../models/message.dart';
import '../models/reaction.dart';

/// ルーム内のグループチャット。
abstract interface class ChatRepository {
  /// メッセージ履歴（古い順）。新着はリアルタイムで流れてくる。
  Stream<List<Message>> watchMessages(String roomId);

  /// テキストを送る。[replyToId] を渡すとそのメッセージへの返信になる。
  Future<void> sendMessage({
    required String roomId,
    required String body,
    String? replyToId,
  });

  Future<void> toggleMessageReaction({
    required String messageId,
    required ReactionKind kind,
  });

  /// ルームのメッセージを既読にする。
  Future<void> markAsRead(String roomId);
}
