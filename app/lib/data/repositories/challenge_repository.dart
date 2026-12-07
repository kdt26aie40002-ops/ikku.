import '../models/challenge.dart';
import '../models/poem.dart';
import '../models/reaction.dart';

/// 「強制ここで一句！」と川柳。
///
/// 発動制限・制限時間・一斉公開はすべてサーバー側で判定する。
/// クライアントの時計がずれていても、ルールは破れない。
abstract interface class ChallengeRepository {
  /// ルームの最新のイベント（まだ一度もなければ null）。
  Stream<Challenge?> watchLatestChallenge(String roomId);

  /// 終了済みのイベントと、公開された川柳（新しい順）。
  Stream<List<ChallengeFeedItem>> watchRoomFeed(String roomId);

  Stream<Challenge?> watchChallenge(String challengeId);

  /// 誰が投稿済みか（イベント中も見られる）。
  Stream<List<Submission>> watchSubmissions(String challengeId);

  /// 見られる川柳。イベント中は自分の投稿だけ、終了後は全員分。
  Stream<List<Poem>> watchPoems(String challengeId);

  /// 発動する。サーバーで最初に受理された1人だけが成功し、
  /// それ以外は [ChallengeCooldownException] になる。
  Future<Challenge> trigger(String roomId);

  /// デモ用。参加しているすべてのルームで発動の待ち時間をなくし、すぐに発動できるようにする。
  /// 開催中のイベントは止めない（締め切りの直後から発動できる）。
  /// 待ち時間をなくしたルームの数を返す。
  Future<int> resetCooldowns();

  /// 川柳を投稿する。イベント中に1人1回だけ。
  Future<void> submitPoem({
    required String challengeId,
    required List<String> lines,
  });

  /// 自分のリアクションを付ける／取り消す。
  Future<void> togglePoemReaction({
    required String poemId,
    required ReactionKind kind,
  });
}
