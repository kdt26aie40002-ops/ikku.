import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/core/errors/app_exception.dart';
import 'package:ikku/data/mock/mock_chat_repository.dart';
import 'package:ikku/data/mock/mock_room_repository.dart';
import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/models/room.dart';

import '../helpers/test_store.dart';

void main() {
  late FakeClock clock;
  late MockStore store;
  late MockRoomRepository rooms;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 12, 4, 12));
    store = createTestStore(clock);
    rooms = MockRoomRepository(store);
  });

  tearDown(() => store.dispose());

  test('ルームを作るとオーナーになり、招待コードが発行される', () async {
    final room = await rooms.createRoom(name: '  新しいルーム ');

    expect(room.name, '新しいルーム');
    final members = await rooms.watchMembers(room.id).first;
    expect(members.single.user.id, alice);
    expect(members.single.isOwner, isTrue);
    final invitation = await rooms.fetchInvitation(room.id);
    expect(invitation.code, hasLength(8));
    expect(await rooms.fetchInvitation(room.id), isA<Invitation>().having(
      (i) => i.code,
      'code',
      invitation.code,
    ));
  });

  test('招待コードで参加できる（ハイフンや小文字でもよい）', () async {
    store.currentUserId = carol;
    expect(await rooms.watchRoom(testRoomId).first, isNull);

    final room = await rooms.joinByCode('abcd-2345');
    await rooms.joinByCode('ABCD2345');

    expect(room.id, testRoomId);
    final members = await rooms.watchMembers(testRoomId).first;
    expect(members.where((m) => m.user.id == carol), hasLength(1));
  });

  test('間違った招待コードでは参加できない', () async {
    store.currentUserId = carol;

    await expectLater(rooms.joinByCode('ZZZZ9999'), throwsA(isA<AppException>()));
  });

  test('招待されていない人には公開ルーム一覧のようなものは見えない', () async {
    store.currentUserId = carol;

    expect(await rooms.watchMyRooms().first, isEmpty);
    expect(await rooms.watchMembers(testRoomId).first, isEmpty);
    await expectLater(rooms.fetchInvitation(testRoomId), throwsA(isA<AppException>()));
  });

  test('オーナーが退出すると、次に古いメンバーがオーナーになる', () async {
    await rooms.leaveRoom(testRoomId);

    store.currentUserId = bob;
    final room = await rooms.watchRoom(testRoomId).first;
    expect(room!.ownerId, bob);
  });

  test('最後の1人が退出するとルームは消える', () async {
    await rooms.leaveRoom(testRoomId);
    store.currentUserId = bob;
    await rooms.leaveRoom(testRoomId);

    expect(store.rooms, isEmpty);
  });

  test('ルームを削除できるのはオーナーだけ', () async {
    store.currentUserId = bob;
    await expectLater(rooms.deleteRoom(testRoomId), throwsA(isA<AppException>()));

    store.currentUserId = alice;
    await rooms.deleteRoom(testRoomId);
    expect(store.rooms, isEmpty);
    expect(store.invitations, isEmpty);
  });

  test('未読数は他人のメッセージだけを数え、既読にすると0になる', () async {
    final chat = MockChatRepository(store);
    store.currentUserId = bob;
    clock.advance(const Duration(minutes: 1));
    await chat.sendMessage(roomId: testRoomId, body: 'やあ');
    await chat.sendMessage(roomId: testRoomId, body: '元気？');

    store.currentUserId = alice;
    var summary = (await rooms.watchMyRooms().first).single;
    expect(summary.unreadCount, 2);

    clock.advance(const Duration(minutes: 1));
    await chat.markAsRead(testRoomId);
    summary = (await rooms.watchMyRooms().first).single;
    expect(summary.unreadCount, 0);
  });
}
