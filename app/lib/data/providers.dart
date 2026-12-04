import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/storage/key_value_store.dart';
import 'mock/demo_controller.dart';
import 'mock/mock_account_repositories.dart';
import 'mock/mock_challenge_repository.dart';
import 'mock/mock_chat_repository.dart';
import 'mock/mock_room_repository.dart';
import 'mock/mock_seed.dart';
import 'mock/mock_store.dart';
import 'models/app_user.dart';
import 'models/challenge.dart';
import 'models/message.dart';
import 'models/notification_settings.dart';
import 'models/poem.dart';
import 'models/room.dart';
import 'repositories/auth_repository.dart';
import 'repositories/challenge_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/room_repository.dart';

// ---- リポジトリ ----
//
// 画面はリポジトリのインターフェースだけを使う。
// Supabase 版を実装したら、ここで返す実装を差し替える。

/// デモ版（サーバーなし）で動いているか。画面にその旨を表示するため。
const usesMockData = true;

/// デモ版のデータ。ブラウザに保存し、同じブラウザのほかのタブと共有する。
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore(
    challengeDuration: Duration(seconds: AppConfig.mockChallengeSeconds),
    storage: ref.watch(keyValueStoreProvider),
  )..open(seed: MockSeed.populate);
  ref.onDispose(store.dispose);
  return store;
});

final demoControllerProvider = Provider<DemoController>(
  (ref) => DemoController(ref.watch(mockStoreProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(ref.watch(mockStoreProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => MockProfileRepository(ref.watch(mockStoreProvider)),
);

final roomRepositoryProvider = Provider<RoomRepository>(
  (ref) => MockRoomRepository(ref.watch(mockStoreProvider)),
);

final challengeRepositoryProvider = Provider<ChallengeRepository>(
  (ref) => MockChallengeRepository(ref.watch(mockStoreProvider)),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => MockChatRepository(ref.watch(mockStoreProvider)),
);

// ---- ログイン中のユーザー ----

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchCurrentUser(),
);

final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authStateProvider).value,
);

/// ユーザーが切り替わったときだけ変わる。購読のやり直しに使う。
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((user) => user?.id)),
);

// ---- ルーム ----

final myRoomsProvider = StreamProvider<List<RoomSummary>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(roomRepositoryProvider).watchMyRooms();
});

final roomSummaryProvider = Provider.autoDispose.family<RoomSummary?, String>(
  (ref, roomId) => ref
      .watch(myRoomsProvider)
      .value
      ?.where((summary) => summary.room.id == roomId)
      .firstOrNull,
);

/// 全ルームの未読メッセージ数の合計（下部ナビゲーションのバッジ）。
final totalUnreadProvider = Provider<int>(
  (ref) =>
      ref
          .watch(myRoomsProvider)
          .value
          ?.fold<int>(0, (sum, summary) => sum + summary.unreadCount) ??
      0,
);

final roomProvider = StreamProvider.autoDispose.family<Room?, String>(
  (ref, roomId) => ref.watch(roomRepositoryProvider).watchRoom(roomId),
);

final roomMembersProvider = StreamProvider.autoDispose
    .family<List<RoomMember>, String>(
      (ref, roomId) => ref.watch(roomRepositoryProvider).watchMembers(roomId),
    );

// ---- 強制ここで一句 ----

final latestChallengeProvider = StreamProvider.autoDispose
    .family<Challenge?, String>(
      (ref, roomId) =>
          ref.watch(challengeRepositoryProvider).watchLatestChallenge(roomId),
    );

final roomFeedProvider = StreamProvider.autoDispose
    .family<List<ChallengeFeedItem>, String>(
      (ref, roomId) =>
          ref.watch(challengeRepositoryProvider).watchRoomFeed(roomId),
    );

final challengeProvider = StreamProvider.autoDispose.family<Challenge?, String>(
  (ref, challengeId) =>
      ref.watch(challengeRepositoryProvider).watchChallenge(challengeId),
);

final submissionsProvider = StreamProvider.autoDispose
    .family<List<Submission>, String>(
      (ref, challengeId) =>
          ref.watch(challengeRepositoryProvider).watchSubmissions(challengeId),
    );

final poemsProvider = StreamProvider.autoDispose.family<List<Poem>, String>(
  (ref, challengeId) =>
      ref.watch(challengeRepositoryProvider).watchPoems(challengeId),
);

// ---- チャット ----

final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>(
      (ref, roomId) => ref.watch(chatRepositoryProvider).watchMessages(roomId),
    );

// ---- 設定 ----

final notificationSettingsProvider =
    StreamProvider.autoDispose<NotificationSettings>(
      (ref) => ref.watch(profileRepositoryProvider).watchNotificationSettings(),
    );
