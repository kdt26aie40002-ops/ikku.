const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// 21:04
String formatClock(DateTime time) {
  final local = time.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// 12月3日(水)
String formatMonthDay(DateTime time) {
  final local = time.toLocal();
  return '${local.month}月${local.day}日(${_weekdays[local.weekday - 1]})';
}

/// 一覧用の短い表記。今日なら時刻、昨日なら「昨日」、それ以外は日付。
String formatListTime(DateTime time, DateTime now) {
  final local = time.toLocal();
  final today = now.toLocal();
  if (isSameDay(local, today)) return formatClock(local);
  if (isSameDay(local, today.subtract(const Duration(days: 1)))) return '昨日';
  if (local.year == today.year) return '${local.month}/${local.day}';
  return '${local.year}/${local.month}/${local.day}';
}

/// 残り時間を 09:59 の形にする。端数は切り上げて、0秒になるまで 00:00 を出さない。
String formatCountdown(Duration remaining) {
  final seconds = remaining.isNegative
      ? 0
      : (remaining.inMilliseconds / 1000).ceil();
  return '${_twoDigits(seconds ~/ 60)}:${_twoDigits(seconds % 60)}';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
