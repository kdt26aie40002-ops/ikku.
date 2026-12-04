import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/local_images.dart';
import '../../core/utils/server_clock.dart';
import '../../core/utils/validators.dart';
import '../models/app_user.dart';
import '../models/notification_settings.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import 'supabase_mappers.dart';
import 'supabase_support.dart';

/// ログイン中のユーザーのプロフィール。ログイン状態やプロフィールが変わったら流し直す。
class SupabaseSession {
  SupabaseSession(this._client) {
    _subscription = _client.auth.onAuthStateChange.listen((_) => reload());
  }

  final SupabaseClient _client;
  final _controller = StreamController<AppUser?>.broadcast();
  late final StreamSubscription<AuthState> _subscription;
  AppUser? _current;
  var _loaded = false;

  Stream<AppUser?> watch() async* {
    if (!_loaded) await reload();
    yield _current;
    yield* _controller.stream;
  }

  Future<void> reload() async {
    final user = _client.auth.currentUser;
    try {
      if (user == null) {
        _emit(null);
        return;
      }
      final row = await _client.from('profiles').select().eq('id', user.id).maybeSingle();
      _emit(row == null ? AppUser(id: user.id, displayName: '') : userFromJson(row));
    } catch (error, stackTrace) {
      _controller.addError(error, stackTrace);
    }
  }

  void _emit(AppUser? user) {
    _loaded = true;
    _current = user;
    if (!_controller.isClosed) _controller.add(user);
  }

  void dispose() {
    _subscription.cancel();
    _controller.close();
  }
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, this._session);

  final SupabaseClient _client;
  final SupabaseSession _session;

  @override
  Stream<AppUser?> watchCurrentUser() => _session.watch();

  @override
  String? get currentEmail => _client.auth.currentUser?.email;

  @override
  Future<void> signIn({required String email, required String password}) => guard(() async {
    await _client.auth.signInWithPassword(email: email.trim(), password: password);
    await _session.reload();
  });

  @override
  Future<void> signUp({required String email, required String password}) => guard(() async {
    final response = await _client.auth.signUp(email: email.trim(), password: password);
    if (response.session == null) {
      // Supabase の「メールアドレスの確認」がオンのとき
      throw const AppException('確認メールを送りました。メールのリンクを開いてから、ログインしてください。');
    }
    await _session.reload();
  });

  @override
  Future<void> signOut() => guard(() async {
    await _client.auth.signOut();
    await _session.reload();
  });

  @override
  Future<void> updatePassword(String newPassword) => guard(() async {
    final error = Validators.password(newPassword);
    if (error != null) throw AppException(error);
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  });
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, this._session, this._clock);

  final SupabaseClient _client;
  final SupabaseSession _session;
  final ServerClock _clock;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException('ログインしてください');
    return id;
  }

  @override
  Future<void> updateProfile({
    required String displayName,
    Uint8List? avatarBytes,
  }) => guard(() async {
    final error = Validators.displayName(displayName);
    if (error != null) throw AppException(error);
    final avatarUrl = avatarBytes == null
        ? null
        : await uploadImage(_client, _userId, 'avatar', avatarBytes);
    await _client.from('profiles').update({
      'display_name': displayName.trim(),
      'avatar_url': ?avatarUrl,
    }).eq('id', _userId);
    await _session.reload();
  });

  @override
  Stream<NotificationSettings> watchNotificationSettings() {
    final userId = _userId;
    return liveQuery(
      _client,
      clock: _clock,
      tables: {'profiles': eqFilter('id', userId)},
      fetch: () async => notificationSettingsFromJson(
        await _client.from('profiles').select().eq('id', userId).single(),
      ),
    );
  }

  @override
  Future<void> updateNotificationSettings(NotificationSettings settings) => guard(() async {
    await _client.from('profiles').update({
      'notify_challenge': settings.challenge,
      'notify_messages': settings.messages,
    }).eq('id', _userId);
  });
}

/// 画像をアップロードして、公開 URL を返す。自分のフォルダ（ユーザーID）に置く。
Future<String> uploadImage(
  SupabaseClient client,
  String userId,
  String name,
  Uint8List bytes,
) async {
  final mimeType = LocalImages.mimeTypeOf(bytes);
  final extension = mimeType.split('/').last;
  final path = '$userId/$name-${DateTime.now().millisecondsSinceEpoch}.$extension';
  await client.storage
      .from('images')
      .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mimeType));
  return client.storage.from('images').getPublicUrl(path);
}
