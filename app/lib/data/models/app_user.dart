import 'package:flutter/foundation.dart';

/// ユーザーのプロフィール。[id] はアカウントごとに一意。
@immutable
class AppUser {
  const AppUser({required this.id, required this.displayName, this.avatarUrl});

  final String id;
  final String displayName;
  final String? avatarUrl;

  /// ユーザー名の設定が済んでいるか（新規登録直後は未設定）。
  bool get hasProfile => displayName.trim().isNotEmpty;

  AppUser copyWith({String? displayName, String? avatarUrl}) {
    return AppUser(
      id: id,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.displayName == displayName &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, displayName, avatarUrl);
}
