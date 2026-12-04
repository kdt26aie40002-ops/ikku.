import 'package:flutter_riverpod/flutter_riverpod.dart';

/// サーバー時刻を基準にした時計。
///
/// 発動制限や制限時間の判定はサーバーだけが行う。この時計はカウントダウンなどの
/// 表示に使うもので、端末の時計がずれていても表示がずれないよう、
/// サーバー時刻との差で補正する。
class ServerClock {
  ServerClock({DateTime Function()? deviceNow})
    : _deviceNow = deviceNow ?? DateTime.now;

  final DateTime Function() _deviceNow;
  Duration _offset = Duration.zero;

  DateTime now() => _deviceNow().add(_offset);

  /// サーバーから受け取った時刻で補正する。往復にかかった時間の半分を通信の遅れとみなす。
  void calibrate({
    required DateTime serverTime,
    required DateTime requestedAt,
    required DateTime receivedAt,
  }) {
    final latency = receivedAt.difference(requestedAt) ~/ 2;
    _offset = serverTime.add(latency).difference(receivedAt);
  }
}

final serverClockProvider = Provider<ServerClock>((ref) => ServerClock());
