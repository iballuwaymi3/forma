/// Same rules as backend/app/engines/muscle.py — keep both in sync.
const double primaryFactor = 1.0;
const double secondaryFactor = 0.5;

enum MuscleStatus { overload, low, belowOptimal, optimal, aboveOptimal }

const Map<String, String> muscleNamesAr = {
  'chest': 'الصدر',
  'upper_back_lats': 'الظهر العلوي واللاتس',
  'front_delts': 'الكتف الأمامي',
  'rear_delts': 'الكتف الخلفي',
  'triceps': 'الترايسبس',
  'biceps': 'البايسبس',
  'quads': 'الأفخاذ الأمامية',
  'hamstrings_glutes': 'الأفخاذ الخلفية والأرداف',
};

class WorkItem {
  const WorkItem({required this.sets, required this.primary, this.secondary = const []});
  final int sets;
  final List<String> primary;
  final List<String> secondary;
}

class MuscleVolume {
  MuscleVolume(this.muscle);
  final String muscle;
  double direct = 0;
  double indirect = 0;

  double get effective => direct + indirect;
  double get indirectRatio => effective == 0 ? 0 : indirect / effective;

  MuscleStatus get status {
    final e = effective;
    if (e > 18) return MuscleStatus.overload;
    if (e < 8) return MuscleStatus.low;
    if (e < 10) return MuscleStatus.belowOptimal;
    if (e <= 16) return MuscleStatus.optimal;
    return MuscleStatus.aboveOptimal;
  }

  bool get overlapWarning => indirect > 0 && indirectRatio > 0.55;

  /// 0..1 على مقياس 0–20 جولة لشريط التقدم
  double get progress => (effective / 20).clamp(0, 1).toDouble();
}

Map<String, MuscleVolume> analyzeWeek(Iterable<WorkItem> items) {
  final out = {for (final m in muscleNamesAr.keys) m: MuscleVolume(m)};
  for (final it in items) {
    if (it.sets <= 0) continue;
    final primary = it.primary.toSet();
    for (final m in primary) {
      out.putIfAbsent(m, () => MuscleVolume(m)).direct += it.sets * primaryFactor;
    }
    for (final m in it.secondary.toSet().difference(primary)) {
      out.putIfAbsent(m, () => MuscleVolume(m)).indirect += it.sets * secondaryFactor;
    }
  }
  return out;
}

String statusMessageAr(MuscleStatus s) => switch (s) {
      MuscleStatus.overload => 'حمل زائد: فوق 18 جولة فعّالة، خطر إجهاد مفصلي',
      MuscleStatus.low => 'نقص حجم: أقل من 8 جولات (المثالي 10–16)',
      MuscleStatus.belowOptimal => 'قريب من المثالي: ارفعها إلى 10 جولات',
      MuscleStatus.optimal => 'نطاق نمو متوازن ومثالي',
      MuscleStatus.aboveOptimal => 'أعلى من المثالي: راقب الاستشفاء',
    };
