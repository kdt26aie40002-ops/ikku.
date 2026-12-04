/// 画面にそのまま表示できるメッセージを持つ例外。
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 発動制限中（1ルームにつき1時間に1回）。同時に押されて先を越された場合もこれになる。
class ChallengeCooldownException extends AppException {
  const ChallengeCooldownException(this.availableAt) : super('まだ発動できません');

  /// 次に発動できる時刻（サーバー時刻）。
  final DateTime availableAt;
}

/// 例外を画面に出す文言に変換する。想定外の例外は中身を見せない。
String errorMessageOf(Object error) => error is AppException
    ? error.message
    : 'うまくいきませんでした。時間をおいてもう一度お試しください。';
