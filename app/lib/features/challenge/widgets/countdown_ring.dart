import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/server_clock.dart';
import '../../../data/models/challenge.dart';

/// 大きな円形のカウントダウン。残り1分を切ると赤くなる。
class CountdownRing extends ConsumerStatefulWidget {
  const CountdownRing({super.key, required this.challenge, this.size = 216});

  final Challenge challenge;
  final double size;

  @override
  ConsumerState<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends ConsumerState<CountdownRing>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = ref.read(serverClockProvider).now();
    // 円をなめらかに減らすため、毎フレーム描き直す
    _ticker = createTicker((_) {
      final now = ref.read(serverClockProvider).now();
      setState(() => _now = now);
      if (!widget.challenge.isActiveAt(now)) _ticker.stop();
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final total = widget.challenge.duration.inMilliseconds;
    final remaining = widget.challenge.remainingAt(_now);
    final progress = total <= 0
        ? 0.0
        : (remaining.inMilliseconds / total).clamp(0.0, 1.0);
    final urgent = remaining <= const Duration(minutes: 1);
    final color = urgent ? AppColors.eventUrgent : palette.text;
    final seconds = (remaining.inMilliseconds / 1000).ceil();

    return Semantics(
      label: '残り${seconds ~/ 60}分${seconds % 60}秒',
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _RingPainter(
            progress: progress,
            color: color,
            trackColor: palette.border,
            strokeWidth: math.max(6, widget.size * 0.045),
          ),
          child: ExcludeSemantics(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatCountdown(remaining),
                    style: TextStyle(
                      fontSize: widget.size * 0.22,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: color,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  if (widget.size >= 160)
                    Text(
                      'のこり',
                      style: TextStyle(fontSize: 13, color: palette.textSecondary),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    // 12時の位置から時計回りに、残り時間の分だけ描く
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
