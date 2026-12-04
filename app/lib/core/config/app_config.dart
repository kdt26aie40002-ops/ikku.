import 'package:flutter/foundation.dart';

/// ビルド時に渡す設定値。
///
/// 値は `flutter run --dart-define-from-file=env/dev.json` で渡す。
/// `env/*.json` は Git 管理外なので、接続情報をソースコードに書かずに済む。
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase の公開用キー（`sb_publishable_...`。旧来の anon キーでもよい）。
  /// アプリに組み込まれる前提のキーで、権限は RLS で守る。service_role キーは絶対に入れない。
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// 招待リンクの先頭部分（例: `https://ikku.example.com/invite/`）。
  /// 空なら、Web では今開いているサイトの `/invite/` を使う。
  static const inviteLinkBase = String.fromEnvironment('INVITE_LINK_BASE');

  /// 仮データモードでの「強制ここで一句！」の制限時間（秒）。
  /// 本番の制限時間（10分）はサーバーが決める。動作確認のときだけ短くする。
  static const mockChallengeSeconds = int.fromEnvironment(
    'MOCK_CHALLENGE_SECONDS',
    defaultValue: 600,
  );

  /// Supabase の接続情報が揃っているか。
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// 招待コードから招待リンクを作る。リンクを作れない環境では null。
  static String? inviteLinkFor(String code) {
    if (inviteLinkBase.isNotEmpty) return '$inviteLinkBase$code';
    if (kIsWeb) return Uri.base.resolve('/invite/$code').toString();
    return null;
  }
}
