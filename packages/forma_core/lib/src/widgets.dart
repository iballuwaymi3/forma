import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'muscle_engine.dart';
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

/// بطاقة عضلة واحدة: الجولات الفعّالة + شريط + تشخيص
class MuscleCard extends StatelessWidget {
  const MuscleCard({super.key, required this.volume});
  final MuscleVolume volume;

  @override
  Widget build(BuildContext context) {
    final m = volume;
    final c = switch (m.status) {
      MuscleStatus.optimal => FormaColors.emerald,
      MuscleStatus.overload => FormaColors.danger,
      _ => FormaColors.amber,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(muscleNamesAr[m.muscle] ?? m.muscle,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
            Text('${m.effective.toStringAsFixed(1)} جولة', style: TextStyle(color: c, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: m.progress, minHeight: 8, color: c, backgroundColor: FormaColors.cardRaised),
          ),
          const SizedBox(height: 6),
          Text('مباشر ${m.direct.toStringAsFixed(1)} · غير مباشر ${m.indirect.toStringAsFixed(1)}',
              style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 4),
          Text('• ${statusMessageAr(m.status)}', style: TextStyle(color: c, fontSize: 13)),
          if (m.overlapWarning)
            const Text('• تداخل: أغلب التحفيز غير مباشر من التمارين المركبة، أضف تمريناً مباشراً',
                style: TextStyle(color: FormaColors.amber, fontSize: 13)),
        ]),
      ),
    );
  }
}
