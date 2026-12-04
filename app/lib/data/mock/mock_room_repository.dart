import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/local_images.dart';
import '../../core/utils/validators.dart';
import '../models/room.dart';
import '../repositories/room_repository.dart';
import 'mock_store.dart';

class MockRoomRepository implements RoomRepository {
  MockRoomRepository(this._store);

  final MockStore _store;

  @override
  Stream<List<RoomSummary>> watchMyRooms() => _store.watch(() {
    final userId = _store.currentUserId;
    if (userId == null) return const <RoomSummary>[];
    final summaries = [
      for (final membership in _store.memberships)
        if (membership.userId == userId) _summaryOf(membership),
    ]..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    return summaries;
  });

  RoomSummary _summaryOf(MockMembership membership) {
    final roomId = membership.roomId;
    final messages =
        _store.messages.values.where((m) => m.roomId == roomId).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final unread = messages
        .where(
          (m) =>
              m.senderId != membership.userId &&
              m.createdAt.isAfter(membership.lastReadAt),
        )
        .length;
    final latest = _store.latestChallengeOf(roomId);
    return RoomSummary(
      room: _store.rooms[roomId]!,
      memberCount: _store.membersOf(roomId).length,
      unreadCount: unread,
      latestChallenge: latest == null ? null : _store.toChallenge(latest),
      lastMessage: messages.isEmpty ? null : _store.toMessage(messages.last),
    );
  }

  @override
  Stream<Room?> watchRoom(String roomId) => _store.watch(
    () => _store.isMember(roomId, _store.currentUserId)
        ? _store.rooms[roomId]
        : null,
  );

  @override
  Stream<List<RoomMember>> watchMembers(String roomId) => _store.watch(() {
    if (!_store.isMember(roomId, _store.currentUserId)) {
      return const <RoomMember>[];
    }
    final members = [
      for (final m in _store.membersOf(roomId))
        RoomMember(user: _store.users[m.userId]!, role: m.role, joinedAt: m.joinedAt),
    ];
    // オーナーを先頭に、あとは参加した順
    members.sort((a, b) {
      if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
      return a.joinedAt.compareTo(b.joinedAt);
    });
    return members;
  });

  @override
  Future<Room> createRoom({required String name, Uint8List? iconBytes}) async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    final error = Validators.roomName(name);
    if (error != null) throw AppException(error);

    final now = _store.now();
    final room = Room(
      id: _store.newId('room'),
      name: name.trim(),
      ownerId: userId,
      createdAt: now,
      iconUrl: iconBytes == null ? null : LocalImages.encode(iconBytes),
    );
    _store.rooms[room.id] = room;
    _store.memberships.add(
      MockMembership(
        roomId: room.id,
        userId: userId,
        role: RoomRole.owner,
        joinedAt: now,
        lastReadAt: now,
      ),
    );
    _store.invitations[_store.newInviteCode()] = room.id;
    _store.notify();
    return room;
  }

  @override
  Future<void> updateRoom(
    String roomId, {
    String? name,
    Uint8List? iconBytes,
  }) async {
    await _store.simulateLatency();
    final userId = _store.requireMember(roomId);
    final room = _store.rooms[roomId]!;
    if (room.ownerId != userId) {
      throw const AppException('ルームを編集できるのはオーナーだけです');
    }
    if (name != null) {
      final error = Validators.roomName(name);
      if (error != null) throw AppException(error);
    }
    _store.rooms[roomId] = room.copyWith(
      name: name?.trim(),
      iconUrl: iconBytes == null ? null : LocalImages.encode(iconBytes),
    );
    _store.notify();
  }

  @override
  Future<Invitation> fetchInvitation(String roomId) async {
    await _store.simulateLatency();
    _store.requireMember(roomId);
    final existing = _store.invitations.entries
        .where((entry) => entry.value == roomId)
        .map((entry) => entry.key)
        .firstOrNull;
    final code = existing ?? _store.newInviteCode();
    _store.invitations[code] = roomId;
    return Invitation(roomId: roomId, code: code);
  }

  @override
  Future<Room> joinByCode(String code) async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    final roomId = _store.invitations[Invitation.normalize(code)];
    final room = roomId == null ? null : _store.rooms[roomId];
    if (room == null) {
      throw const AppException('招待コードが見つかりません。もう一度確認してください。');
    }
    if (!_store.isMember(room.id, userId)) {
      final now = _store.now();
      _store.memberships.add(
        MockMembership(
          roomId: room.id,
          userId: userId,
          role: RoomRole.member,
          joinedAt: now,
          lastReadAt: now,
        ),
      );
      _store.notify();
    }
    return room;
  }

  @override
  Future<void> leaveRoom(String roomId) async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    final membership = _store.membershipOf(roomId, userId);
    if (membership == null) return;
    _store.memberships.remove(membership);

    final remaining = _store.membersOf(roomId);
    if (remaining.isEmpty) {
      _store.deleteRoomData(roomId);
    } else if (membership.role == RoomRole.owner) {
      final nextOwner = remaining.first;
      nextOwner.role = RoomRole.owner;
      _store.rooms[roomId] = _store.rooms[roomId]!.copyWith(
        ownerId: nextOwner.userId,
      );
    }
    _store.notify();
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    await _store.simulateLatency();
    final userId = _store.requireMember(roomId);
    if (_store.rooms[roomId]!.ownerId != userId) {
      throw const AppException('ルームを削除できるのはオーナーだけです');
    }
    _store.deleteRoomData(roomId);
    _store.notify();
  }
}
