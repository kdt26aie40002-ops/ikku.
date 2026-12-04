/// 入力チェック。問題があれば表示用のメッセージを、なければ null を返す。
///
/// 画面とリポジトリの両方で使う。最終的なチェックはサーバー側でも行う。
abstract final class Validators {
  static const displayNameMaxLength = 20;
  static const roomNameMaxLength = 20;
  static const passwordMinLength = 8;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'メールアドレスを入力してください';
    if (!_emailPattern.hasMatch(email)) return 'メールアドレスの形式が正しくありません';
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').length < passwordMinLength) {
      return 'パスワードは$passwordMinLength文字以上にしてください';
    }
    return null;
  }

  static String? displayName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'ユーザー名を入力してください';
    if (name.runes.length > displayNameMaxLength) {
      return 'ユーザー名は$displayNameMaxLength文字までです';
    }
    return null;
  }

  static String? roomName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'ルーム名を入力してください';
    if (name.runes.length > roomNameMaxLength) {
      return 'ルーム名は$roomNameMaxLength文字までです';
    }
    return null;
  }
}
