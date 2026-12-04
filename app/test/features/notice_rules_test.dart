import 'package:flutter_test/flutter_test.dart';
import 'package:ikku/data/models/app_user.dart';
import 'package:ikku/data/models/challenge.dart';
import 'package:ikku/data/models/message.dart';
import 'package:ikku/data/models/room.dart';
import 'package:ikku/features/notifications/notice_rules.dart';

void main() {
  final now = DateTime(2026, 12, 4, 12);
  const me = AppUser(id: 'me', displayName: 'ゆう');
  const friend = AppUser(id: 'friend', displayName: 'みお');
  final room = Room(id: 'room-1', name: 'バイト終わり組', ownerId: 'me', createdAt: now);

  RoomSummary summary({Challenge? challenge, Message? message}) => RoomSummary(
    room: room,
    memberCount: 2,
    unreadCount: 0,
    latestChallenge: challenge,
    lastMessage: message,
  );

  Challenge challengeBy(AppUser user, {String id = 'c-1', DateTime? startedAt}) {
    final start = startedAt ?? now;
    return Challenge(
      id: id,
      roomId: room.id,
      triggeredBy: user,
      startedAt: start,
      endsAt: start.add(const Duration(minutes: 10)),
      nextAvailableAt: start.add(const Duration(hours: 1)),
    );
  }

  Message messageFrom(AppUser user, {String id = 'm-1'}) => Message(
    id: id,
    roomId: room.id,
    sender: user,
    body: 'やっほー',
    createdAt: now,
  );

  List<AppNotice> detect(RoomSummary before, RoomSummary after) => detectNotices(
    before: [before],
    after: [after],
    myUserId: me.id,
    now: now,
  );

  test('友達が発動したら知らせる', () {
    final notices = detect(summary(), summary(challenge: challengeBy(friend)));

    expect(notices.single.kind, NoticeKind.challenge);
    expect(notices.single.body, contains('みおさんが「バイト終わり組」で発動'));
    expect(notices.single.location, '/challenges/c-1');
  });

  test('自分で発動したときは知らせない', () {
    expect(detect(summary(), summary(challenge: challengeBy(me))), isEmpty);
  });

  test('すでに終わったイベントは知らせない', () {
    final old = challengeBy(friend, startedAt: now.subtract(const Duration(hours: 1)));

    expect(detect(summary(), summary(challenge: old)), isEmpty);
  });

  test('友達からのメッセージは知らせ、自分のメッセージは知らせない', () {
    final fromFriend = detect(summary(), summary(message: messageFrom(friend)));
    final fromMe = detect(summary(), summary(message: messageFrom(me)));

    expect(fromFriend.single.kind, NoticeKind.message);
    expect(fromFriend.single.body, 'みお：やっほー');
    expect(fromMe, isEmpty);
  });

  test('変化がなければ知らせない', () {
    final current = summary(challenge: challengeBy(friend), message: messageFrom(friend));

    expect(detect(current, current), isEmpty);
  });

  test('新しく参加したルームの、参加前の出来事は知らせない', () {
    final notices = detectNotices(
      before: const [],
      after: [summary(challenge: challengeBy(friend), message: messageFrom(friend))],
      myUserId: me.id,
      now: now,
    );

    expect(notices, isEmpty);
  });
}
