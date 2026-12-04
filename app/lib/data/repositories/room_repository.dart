import 'package:flutter/foundation.dart';

import '../models/room.dart';

/// ルームの作成・参加・退出など。
///
/// どのメソッドも、自分がメンバーのルームしか扱えない（サーバー側でも制限する）。
abstract interface class RoomRepository {
  /// 自分が参加しているルームの一覧（最後に動きがあった順）。
  Stream<List<RoomSummary>> watchMyRooms();

  /// メンバーでないルームは null。
  Stream<Room?> watchRoom(String roomId);

  Stream<List<RoomMember>> watchMembers(String roomId);

  Future<Room> createRoom({required String name, Uint8List? iconBytes});

  /// ルーム名・アイコンの変更（オーナーのみ）。
  Future<void> updateRoom(String roomId, {String? name, Uint8List? iconBytes});

  /// ルームの招待コードを取得する（なければ発行する）。
  Future<Invitation> fetchInvitation(String roomId);

  /// 招待コードで参加する。すでにメンバーならそのルームを返す。
  Future<Room> joinByCode(String code);

  /// 退出する。オーナーが退出すると、いちばん古いメンバーがオーナーになる。
  Future<void> leaveRoom(String roomId);

  /// ルームを削除する（オーナーのみ）。川柳やメッセージもすべて消える。
  Future<void> deleteRoom(String roomId);
}
