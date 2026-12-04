import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/local_images.dart';
import '../../core/utils/validators.dart';
import '../models/app_user.dart';
import '../models/notification_settings.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import 'mock_store.dart';

/// デモ版のアカウント。パスワードは保存せず、8文字以上なら通す。
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._store);

  final MockStore _store;

  @override
  Stream<AppUser?> watchCurrentUser() => _store.watch(() => _store.currentUser);

  @override
  String? get currentEmail => _store.currentEmail;

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _store.simulateLatency();
    _validate(email, password);
    final userId = _userIdOf(email);
    if (userId == null) {
      throw const AppException('このメールアドレスは登録されていません');
    }
    _store.currentUserId = userId;
    _store.notify();
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    await _store.simulateLatency();
    _validate(email, password);
    if (_userIdOf(email) != null) {
      throw const AppException('このメールアドレスはすでに登録されています');
    }
    final userId = _store.newId('user');
    _store.users[userId] = AppUser(id: userId, displayName: '');
    _store.emails[userId] = email.trim();
    _store.currentUserId = userId;
    _store.notify();
  }

  @override
  Future<void> signOut() async {
    await _store.simulateLatency();
    _store.currentUserId = null;
    _store.notify();
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _store.simulateLatency();
    _store.requireUserId();
    final error = Validators.password(newPassword);
    if (error != null) throw AppException(error);
  }

  String? _userIdOf(String email) {
    final normalized = email.trim().toLowerCase();
    return _store.emails.entries
        .where((entry) => entry.value.toLowerCase() == normalized)
        .map((entry) => entry.key)
        .firstOrNull;
  }

  void _validate(String email, String password) {
    final error = Validators.email(email) ?? Validators.password(password);
    if (error != null) throw AppException(error);
  }
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._store);

  final MockStore _store;

  @override
  Future<void> updateProfile({
    required String displayName,
    Uint8List? avatarBytes,
  }) async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    final error = Validators.displayName(displayName);
    if (error != null) throw AppException(error);
    _store.users[userId] = _store.users[userId]!.copyWith(
      displayName: displayName.trim(),
      avatarUrl: avatarBytes == null ? null : LocalImages.encode(avatarBytes),
    );
    _store.notify();
  }

  @override
  Stream<NotificationSettings> watchNotificationSettings() =>
      _store.watch(() => _store.notificationSettingsOf(_store.currentUserId));

  @override
  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    await _store.simulateLatency();
    final userId = _store.requireUserId();
    _store.notificationSettingsByUser[userId] = settings;
    _store.notify();
  }
}
