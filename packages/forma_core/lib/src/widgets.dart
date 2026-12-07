import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// مؤشر الجاهزية الدائري
class ReadinessRing extends StatelessWidget {
  const ReadinessRing({super.key, required this.score, this.size = 180});
  final int? score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = FormaColors.readiness(score);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(((score ?? 0) / 100).clamp(0, 1).toDouble(), color),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(score == null ? '—' : '$score%',
                style: TextStyle(fontSize: size / 5, fontWeight: FontWeight.bold, color: color)),
            const Text('الجاهزية', style: TextStyle(color: FormaColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width / 12;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final bg = Paint()
      ..color = FormaColors.cardRaised
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, 2 * math.pi, false, bg);
    canvas.drawArc(r, -math.pi / 2, 2 * math.pi * value, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// شارة نسبة الجاهزية الصغيرة في القوائم
class ReadinessBadge extends StatelessWidget {
  const ReadinessBadge({super.key, required this.score});
  final int? score;

  @override
  Widget build(BuildContext context) {
    final c = FormaColors.readiness(score);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c),
      ),
      child: Text(score == null ? 'بدون تقييم' : '$score%',
          style: TextStyle(color: c, fontWeight: FontWeight.w600)),
    );
  }
}
