import '../../core/errors/app_exception.dart';
import '../models/message.dart';
import '../models/reaction.dart';
import '../repositories/chat_repository.dart';
import 'mock_store.dart';

class MockChatRepository implements ChatRepository {
  MockChatRepository(this._store);

  final MockStore _store;

  @override
  Stream<List<Message>> watchMessages(String roomId) => _store.watch(() {
    if (!_store.isMember(roomId, _store.currentUserId)) {
      return const <Message>[];
    }
    final rows =
        _store.messages.values.where((m) => m.roomId == roomId).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return [for (final row in rows) _store.toMessage(row)];
  });

  @override
  Future<void> sendMessage({
    required String roomId,
    required String body,
    String? replyToId,
  }) async {
    await _store.simulateLatency();
    final userId = _store.requireMember(roomId);
    final text = body.trim();
    if (text.isEmpty) throw const AppException('メッセージを入力してください');
    if (text.runes.length > Message.maxLength) {
      throw const AppException('メッセージは${Message.maxLength}文字までです');
    }
    if (replyToId != null && _store.messages[replyToId]?.roomId != roomId) {
      throw const AppException('返信先のメッセージが見つかりません');
    }
    final now = _store.now();
    final id = _store.newId('msg');
    _store.messages[id] = MockMessage(
      id: id,
      roomId: roomId,
      senderId: userId,
      body: text,
      createdAt: now,
      replyToId: replyToId,
    );
    _store.membershipOf(roomId, userId)!.lastReadAt = now;
    _store.notify();
  }

  @override
  Future<void> toggleMessageReaction({
    required String messageId,
    required ReactionKind kind,
  }) async {
    final message = _store.messages[messageId];
    if (message == null) throw const AppException('メッセージが見つかりません');
    final userId = _store.requireMember(message.roomId);
    final reaction = (targetId: messageId, userId: userId, kind: kind);
    if (!_store.messageReactions.remove(reaction)) {
      _store.messageReactions.add(reaction);
    }
    _store.notify();
  }

  @override
  Future<void> markAsRead(String roomId) async {
    final userId = _store.currentUserId;
    final membership = _store.membershipOf(roomId, userId);
    if (membership == null) return;
    final hadUnread = _store.messages.values.any(
      (m) =>
          m.roomId == roomId &&
          m.senderId != userId &&
          m.createdAt.isAfter(membership.lastReadAt),
    );
    membership.lastReadAt = _store.now();
    // 変化があったときだけ知らせる（知らせると一覧が描き直されるため）
    if (hadUnread) _store.notify();
  }
}
