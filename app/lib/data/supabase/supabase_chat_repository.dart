import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/server_clock.dart';
import '../models/message.dart';
import '../models/reaction.dart';
import '../repositories/chat_repository.dart';
import 'supabase_mappers.dart';
import 'supabase_support.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client, this._clock);

  final SupabaseClient _client;
  final ServerClock _clock;

  @override
  Stream<List<Message>> watchMessages(String roomId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'messages': eqFilter('room_id', roomId), 'message_reactions': null},
    fetch: () async {
      final rows = await _client.rpc<List<dynamic>>('get_messages', params: {'p_room': roomId});
      final myId = _client.auth.currentUser?.id;
      return [for (final row in rows) messageFromJson(Json.from(row as Map), myId)];
    },
  );

  @override
  Future<void> sendMessage({
    required String roomId,
    required String body,
    String? replyToId,
  }) => guard(
    () async {
      final text = body.trim();
      if (text.isEmpty) throw const AppException('メッセージを入力してください');
      if (text.runes.length > Message.maxLength) {
        throw const AppException('メッセージは${Message.maxLength}文字までです');
      }
      await _client.from('messages').insert({
        'room_id': roomId,
        'sender_id': _client.auth.currentUser?.id,
        'body': text,
        'reply_to_id': replyToId,
      });
      await markAsRead(roomId);
    },
    codes: const {'42501': 'このルームにはメッセージを送れません'},
  );

  @override
  Future<void> toggleMessageReaction({
    required String messageId,
    required ReactionKind kind,
  }) => guard(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AppException('ログインしてください');
    final match = {'message_id': messageId, 'user_id': userId, 'kind': kind.name};
    final removed = await _client.from('message_reactions').delete().match(match).select();
    if (removed.isEmpty) await _client.from('message_reactions').insert(match);
  });

  @override
  Future<void> markAsRead(String roomId) =>
      guard(() => _client.rpc<void>('mark_read', params: {'p_room': roomId}));
}
