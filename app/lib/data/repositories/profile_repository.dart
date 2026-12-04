import 'package:flutter/foundation.dart';

import '../models/notification_settings.dart';

/// 自分のプロフィールと設定。
abstract interface class ProfileRepository {
  /// [avatarBytes] を渡したときだけプロフィール画像を差し替える。
  Future<void> updateProfile({
    required String displayName,
    Uint8List? avatarBytes,
  });

  Stream<NotificationSettings> watchNotificationSettings();

  Future<void> updateNotificationSettings(NotificationSettings settings);
}
