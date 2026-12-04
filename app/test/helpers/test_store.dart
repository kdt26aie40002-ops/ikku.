import 'package:ikku/data/mock/mock_store.dart';
import 'package:ikku/data/models/app_user.dart';
import 'package:ikku/data/models/room.dart';

/// テスト用に時刻を進められる時計。
class FakeClock {
  FakeClock(this.now);

  DateTime now;

  void advance(Duration duration) => now = now.add(duration);
}

const alice = 'user-alice';
const bob = 'user-bob';
const carol = 'user-carol';
const testRoomId = 'room-test';

/// alice・bob がメンバーのルームが1つあるストア。carol は部外者。
MockStore createTestStore(
  FakeClock clock, {
  Duration challengeDuration = const Duration(minutes: 10),
}) {
  final store = MockStore(
    challengeDuration: challengeDuration,
    latency: Duration.zero,
    simulateOthers: false,
    clock: () => clock.now,
  );
  for (final (id, name) in [(alice, 'アリス'), (bob, 'ボブ'), (carol, 'キャロル')]) {
    store.users[id] = AppUser(id: id, displayName: name);
  }
  store.rooms[testRoomId] = Room(
    id: testRoomId,
    name: 'テストルーム',
    ownerId: alice,
    createdAt: clock.now,
  );
  for (final (index, userId) in [alice, bob].indexed) {
    store.memberships.add(
      MockMembership(
        roomId: testRoomId,
        userId: userId,
        role: userId == alice ? RoomRole.owner : RoomRole.member,
        joinedAt: clock.now.add(Duration(seconds: index)),
        lastReadAt: clock.now,
      ),
    );
  }
  store.invitations['ABCD2345'] = testRoomId;
  store.currentUserId = alice;
  return store;
}
