import '../models/app_user.dart';

/// ログイン・新規登録など、アカウントの操作。
abstract interface class AuthRepository {
  /// ログイン中のユーザー（未ログインなら null）。プロフィールの変更も流れてくる。
  Stream<AppUser?> watchCurrentUser();

  /// ログイン中のメールアドレス。
  String? get currentEmail;

  Future<void> signIn({required String email, required String password});

  /// 登録するとそのままログイン状態になる。ユーザー名は未設定。
  Future<void> signUp({required String email, required String password});

  Future<void> signOut();

  Future<void> updatePassword(String newPassword);
}
