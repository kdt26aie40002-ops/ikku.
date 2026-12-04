import 'package:flutter/foundation.dart';

import 'app_user.dart';
import 'challenge.dart';
import 'message.dart';

enum RoomRole { owner, member }

/// 友達同士のルーム。招待された人しか参加・閲覧できない。
@immutable
class Room {
  const Room({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.createdAt,
    this.iconUrl,
  });

  final String id;
  final String name;
  final String? iconUrl;
  final String ownerId;
  final DateTime createdAt;

  Room copyWith({String? name, String? iconUrl, String? ownerId}) {
    return Room(
      id: id,
      name: name ?? this.name,
      iconUrl: iconUrl ?? this.iconUrl,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt,
    );
  }
}

@immutable
class RoomMember {
  const RoomMember({
    required this.user,
    required this.role,
    required this.joinedAt,
  });

  final AppUser user;
  final RoomRole role;
  final DateTime joinedAt;

  bool get isOwner => role == RoomRole.owner;
}

/// ホームやメッセージ一覧に出す、ルームの概要。
@immutable
class RoomSummary {
  const RoomSummary({
    required this.room,
    required this.memberCount,
    required this.unreadCount,
    this.latestChallenge,
    this.lastMessage,
  });

  final Room room;
  final int memberCount;

  /// 自分がまだ読んでいないメッセージの数。
  final int unreadCount;
  final Challenge? latestChallenge;
  final Message? lastMessage;

  /// 一覧の並び順に使う、最後に動きがあった時刻。
  DateTime get lastActivityAt {
    var latest = room.createdAt;
    for (final time in [latestChallenge?.startedAt, lastMessage?.createdAt]) {
      if (time != null && time.isAfter(latest)) latest = time;
    }
    return latest;
  }
}

/// ルームへの招待。コードを知っている人だけが参加できる。
@immutable
class Invitation {
  const Invitation({required this.roomId, required this.code});

  final String roomId;

  /// 8文字の英数字（大文字）。
  final String code;

  /// 表示用（例: K7Q2-M9XP）。
  String get displayCode => code.length == 8
      ? '${code.substring(0, 4)}-${code.substring(4)}'
      : code;

  /// 入力されたコードをそろえる（ハイフンや空白を除いて大文字にする）。
  static String normalize(String input) =>
      input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
}
