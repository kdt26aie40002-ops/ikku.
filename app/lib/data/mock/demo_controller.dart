import '../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import 'mock_seed.dart';
import 'mock_store.dart';

/// デモ版だけの操作（デモユーザーでのログイン、データの初期化）。
class DemoController {
  DemoController(this._store);

  final MockStore _store;

  /// ログイン画面に並べるユーザー。
  List<AppUser> get demoUsers => [
    for (final userId in MockSeed.demoUserIds) ?_store.users[userId],
  ];

  /// このタブ（ウィンドウ）で、指定したユーザーとしてログインする。
  Future<void> signInAs(String userId) async {
    await _store.simulateLatency();
    if (!_store.users.containsKey(userId)) {
      throw const AppException('ユーザーが見つかりません');
    }
    _store.currentUserId = userId;
    _store.notify();
  }

  /// デモデータを最初の状態に戻す。
  void reset() => _store.reset();
}
