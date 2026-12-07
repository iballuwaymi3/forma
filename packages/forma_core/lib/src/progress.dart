class InBodyScan {
  const InBodyScan({required this.date, this.weightKg, this.muscleMassKg, this.bodyFatPct});
  final DateTime date;
  final double? weightKg;
  final double? muscleMassKg;
  final double? bodyFatPct;

  factory InBodyScan.fromJson(Map<String, dynamic> j) => InBodyScan(
        date: DateTime.parse(j['scanned_on'] as String),
        weightKg: (j['weight_kg'] as num?)?.toDouble(),
        muscleMassKg: (j['muscle_mass_kg'] as num?)?.toDouble(),
        bodyFatPct: (j['body_fat_pct'] as num?)?.toDouble(),
      );
}

/// يقرأ أرقام InBody من نص الورقة (OCR).
/// يدعم الإنجليزي (SMM / Skeletal Muscle Mass / PBF / Percent Body Fat / Weight) والعربي.
InBodyScan parseInBodyText(String raw, {DateTime? date}) {
  final t = raw.replaceAll(',', '.');
  double? find(List<String> labels) {
    for (final l in labels) {
      final m = RegExp('$l[^0-9]{0,25}(\\d{1,3}(?:\\.\\d)?)', caseSensitive: false).firstMatch(t);
      if (m != null) return double.tryParse(m.group(1)!);
    }
    return null;
  }

  return InBodyScan(
    date: date ?? DateTime.now(),
    weightKg: find(['Weight', 'الوزن']),
    muscleMassKg: find(['Skeletal Muscle Mass', 'SMM', 'الكتلة العضلية', 'كتلة العضلات']),
    bodyFatPct: find(['Percent Body Fat', 'PBF', 'نسبة الدهون', 'Body Fat %']),
  );
}

const photoAnglesAr = {'front': 'أمامي', 'side': 'جانبي', 'back': 'خلفي'};

class ProgressPhoto {
  const ProgressPhoto({required this.angle, required this.weekStart, this.url, this.localPath});
  final String angle;
  final DateTime weekStart;
  final String? url;
  final String? localPath;

  factory ProgressPhoto.fromJson(Map<String, dynamic> j) => ProgressPhoto(
        angle: j['angle'] as String,
        weekStart: DateTime.parse(j['week_start'] as String),
        url: j['url'] as String?,
      );
}

final demoInBody = <InBodyScan>[
  InBodyScan(date: DateTime(2026, 10, 12), weightKg: 88.4, muscleMassKg: 36.1, bodyFatPct: 24.8),
  InBodyScan(date: DateTime(2026, 11, 9), weightKg: 86.9, muscleMassKg: 36.6, bodyFatPct: 23.1),
  InBodyScan(date: DateTime(2026, 12, 7), weightKg: 85.7, muscleMassKg: 37.0, bodyFatPct: 21.9),
];
