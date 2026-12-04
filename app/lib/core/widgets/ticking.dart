import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/server_clock.dart';

/// 一定間隔で描き直し、そのときのサーバー時刻を渡す。カウントダウン表示に使う。
class Ticking extends ConsumerStatefulWidget {
  const Ticking({
    super.key,
    required this.builder,
    this.interval = const Duration(milliseconds: 250),
  });

  final Widget Function(BuildContext context, DateTime now) builder;
  final Duration interval;

  @override
  ConsumerState<Ticking> createState() => _TickingState();
}

class _TickingState extends ConsumerState<Ticking> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, ref.read(serverClockProvider).now());
  }
}
