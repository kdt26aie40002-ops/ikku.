import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/server_clock.dart';
import '../../core/utils/validators.dart';
import '../models/room.dart';
import '../repositories/room_repository.dart';
import 'supabase_account_repositories.dart';
import 'supabase_mappers.dart';
import 'supabase_support.dart';

class SupabaseRoomRepository implements RoomRepository {
  SupabaseRoomRepository(this._client, this._clock);

  final SupabaseClient _client;
  final ServerClock _clock;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException('ログインしてください');
    return id;
  }

  @override
  Stream<List<RoomSummary>> watchMyRooms() => liveQuery(
    _client,
    clock: _clock,
    tables: const {
      'rooms': null,
      'room_members': null,
      'challenges': null,
      'messages': null,
    },
    fetch: () async {
      final rows = await _client.rpc<List<dynamic>>('my_room_summaries');
      final summaries = [for (final row in rows) summaryFromJson(Json.from(row as Map))]
        ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
      return summaries;
    },
  );

  @override
  Stream<Room?> watchRoom(String roomId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'rooms': eqFilter('id', roomId), 'room_members': eqFilter('room_id', roomId)},
    fetch: () async {
      final row = await _client.from('rooms').select().eq('id', roomId).maybeSingle();
      return row == null ? null : roomFromJson(row);
    },
  );

  @override
  Stream<List<RoomMember>> watchMembers(String roomId) => liveQuery(
    _client,
    clock: _clock,
    tables: {'room_members': eqFilter('room_id', roomId), 'profiles': null},
    fetch: () async {
      final rows = await _client.rpc<List<dynamic>>(
        'get_room_members',
        params: {'p_room': roomId},
      );
      return [for (final row in rows) memberFromJson(Json.from(row as Map))];
    },
  );

  @override
  Future<Room> createRoom({required String name, Uint8List? iconBytes}) => guard(() async {
    final error = Validators.roomName(name);
    if (error != null) throw AppException(error);
    final iconUrl = iconBytes == null
        ? null
        : await uploadImage(_client, _userId, 'room', iconBytes);
    final roomId = await _client.rpc<String>(
      'create_room',
      params: {'p_name': name.trim(), 'p_icon_url': iconUrl},
    );
    return _fetchRoom(roomId);
  });

  @override
  Future<void> updateRoom(
    String roomId, {
    String? name,
    Uint8List? iconBytes,
  }) => guard(() async {
    if (name != null) {
      final error = Validators.roomName(name);
      if (error != null) throw AppException(error);
    }
    final iconUrl = iconBytes == null
        ? null
        : await uploadImage(_client, _userId, 'room', iconBytes);
    final updated = await _client
        .from('rooms')
        .update({'name': ?name?.trim(), 'icon_url': ?iconUrl})
        .eq('id', roomId)
        .select();
    if (updated.isEmpty) throw const AppException('ルームを編集できるのはオーナーだけです');
  });

  @override
  Future<Invitation> fetchInvitation(String roomId) => guard(() async {
    final code = await _client.rpc<String>('get_invitation', params: {'p_room': roomId});
    return Invitation(roomId: roomId, code: code);
  });

  @override
  Future<Room> joinByCode(String code) => guard(() async {
    final roomId = await _client.rpc<String>('join_room', params: {'p_code': code});
    return _fetchRoom(roomId);
  });

  @override
  Future<void> leaveRoom(String roomId) =>
      guard(() => _client.rpc<void>('leave_room', params: {'p_room': roomId}));

  @override
  Future<void> deleteRoom(String roomId) =>
      guard(() => _client.rpc<void>('delete_room', params: {'p_room': roomId}));

  Future<Room> _fetchRoom(String roomId) async =>
      roomFromJson(await _client.from('rooms').select().eq('id', roomId).single());
}
