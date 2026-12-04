import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/server_clock.dart';

/// サーバーのエラーを、画面に出せる [AppException] に変える。
Future<T> guard<T>(
  Future<T> Function() action, {
  Map<String, String> codes = const {},
}) async {
  try {
    return await action();
  } on AppException {
    rethrow;
  } on PostgrestException catch (error) {
    throw _fromPostgrest(error, codes);
  } on AuthException catch (error) {
    throw AppException(_authMessage(error));
  } on StorageException {
    throw const AppException('画像をアップロードできませんでした');
  }
}

AppException _fromPostgrest(PostgrestException error, Map<String, String> codes) {
  final message = error.message;
  if (message.contains('COOLDOWN')) {
    final availableAt = DateTime.tryParse('${error.details}');
    return ChallengeCooldownException(availableAt ?? DateTime.now());
  }
  const known = {
    'NOT_AUTHENTICATED': 'ログインしてください',
    'NOT_MEMBER': 'このルームのメンバーではありません',
    'INVALID_CODE': '招待コードが見つかりません。もう一度確認してください。',
    'NOT_OWNER': 'この操作はオーナーだけができます',
  };
  for (final entry in known.entries) {
    if (message.contains(entry.key)) return AppException(entry.value);
  }
  final byCode = codes[error.code];
  if (byCode != null) return AppException(byCode);
  debugPrint('Supabase error: ${error.code} $message');
  return const AppException('うまくいきませんでした。時間をおいてもう一度お試しください。');
}

String _authMessage(AuthException error) => switch (error.code) {
  'invalid_credentials' => 'メールアドレスかパスワードが違います',
  'user_already_exists' || 'email_exists' => 'このメールアドレスはすでに登録されています',
  'weak_password' => 'パスワードが弱すぎます。8文字以上にしてください',
  'email_not_confirmed' => 'メールアドレスの確認が済んでいません。届いたメールのリンクを開いてください',
  'over_request_rate_limit' || 'over_email_send_rate_limit' =>
    '操作が多すぎます。少し待ってからもう一度お試しください',
  _ => 'ログインできませんでした。時間をおいてもう一度お試しください',
};

/// 読み出した結果を流し、関係するテーブルが変わったら読み込み直す（Realtime）。
///
/// [refreshAt] を返すと、その時刻（サーバー時刻）にも読み込み直す。
/// 締め切りで句が公開されるときのように、データは変わらず見え方だけが変わる場合に使う。
Stream<T> liveQuery<T>(
  SupabaseClient client, {
  required Future<T> Function() fetch,
  required Map<String, PostgresChangeFilter?> tables,
  required ServerClock clock,
  DateTime? Function(T value)? refreshAt,
}) {
  late final StreamController<T> controller;
  RealtimeChannel? channel;
  Timer? debounce;
  Timer? refreshTimer;
  var loading = false;
  var pending = false;

  Future<void> load() async {
    if (loading) {
      pending = true;
      return;
    }
    loading = true;
    try {
      final value = await guard(fetch);
      if (controller.isClosed) return;
      controller.add(value);
      refreshTimer?.cancel();
      final at = refreshAt?.call(value);
      if (at != null) {
        final delay = at.difference(clock.now()) + const Duration(milliseconds: 300);
        if (!delay.isNegative) refreshTimer = Timer(delay, load);
      }
    } catch (error, stackTrace) {
      if (!controller.isClosed) controller.addError(error, stackTrace);
    } finally {
      loading = false;
      if (pending) {
        pending = false;
        unawaited(load());
      }
    }
  }

  void scheduleLoad() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 150), load);
  }

  controller = StreamController<T>(
    onListen: () {
      var realtime = client.channel('live-${identityHashCode(controller)}-${DateTime.now().microsecondsSinceEpoch}');
      for (final MapEntry(key: table, value: filter) in tables.entries) {
        realtime = realtime.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: filter,
          callback: (_) => scheduleLoad(),
        );
      }
      channel = realtime..subscribe();
      unawaited(load());
    },
    onCancel: () async {
      debounce?.cancel();
      refreshTimer?.cancel();
      final current = channel;
      if (current != null) await client.removeChannel(current);
    },
  );
  return controller.stream;
}

PostgresChangeFilter eqFilter(String column, String value) => PostgresChangeFilter(
  type: PostgresChangeFilterType.eq,
  column: column,
  value: value,
);
