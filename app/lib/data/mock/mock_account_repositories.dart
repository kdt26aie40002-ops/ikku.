import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/local_images.dart';
import '../../core/utils/validators.dart';
import '../models/app_user.dart';
import '../models/notification_settings.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import 'mock_seed.dart';
import 'mock_store.dart';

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
    // 仮データモードでは、どのメールアドレスでもサンプルのユーザーとしてログインする
    _store.currentUserId = MockSeed.meId;
    _store.currentEmail = email.trim();
    _store.notify();
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    await _store.simulateLatency();
    _validate(email, password);
    final userId = _store.newId('user');
    _store.users[userId] = AppUser(id: userId, displayName: '');
    _store.currentUserId = userId;
    _store.currentEmail = email.trim();
    _store.notify();
  }

  @override
  Future<void> signOut() async {
    await _store.simulateLatency();
    _store.currentUserId = null;
    _store.currentEmail = null;
    _store.notify();
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _store.simulateLatency();
    _store.requireUserId();
    final error = Validators.password(newPassword);
    if (error != null) throw AppException(error);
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
      avatarUrl: avatarBytes == null ? null : LocalImages.put(avatarBytes),
    );
    _store.notify();
  }

  @override
  Stream<NotificationSettings> watchNotificationSettings() =>
      _store.watch(() => _store.notificationSettings);

  @override
  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    await _store.simulateLatency();
    _store.requireUserId();
    _store.notificationSettings = settings;
    _store.notify();
  }
}
