/// تسجيل التغذية اليومي (أرقام) + أهداف الكابتن + حساب الالتزام.
class NutritionLog {
  NutritionLog({
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    int? calories,
    this.waterMl = 0,
  }) : _calories = calories;

  int proteinG;
  int carbsG;
  int fatG;
  int waterMl;

  /// null = محسوب تلقائياً من الماكروز
  int? _calories;

  int get macroCalories => proteinG * 4 + carbsG * 4 + fatG * 9;
  int get calories => _calories ?? macroCalories;
  bool get caloriesOverridden => _calories != null;
  set caloriesOverride(int? v) => _calories = v;

  Map<String, dynamic> toJson(DateTime date) => {
        'log_date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'calories': calories,
        'water_ml': waterMl,
      };
}

class NutritionTargets {
  const NutritionTargets({
    this.proteinG = 160,
    this.carbsG = 250,
    this.fatG = 70,
    this.calories = 2270,
    this.waterMl = 3000,
  });

  final int proteinG;
  final int carbsG;
  final int fatG;
  final int calories;
  final int waterMl;

  factory NutritionTargets.fromJson(Map<String, dynamic> j) => NutritionTargets(
        proteinG: (j['protein_target_g'] as int?) ?? 160,
        carbsG: (j['carbs_target_g'] as int?) ?? 250,
        fatG: (j['fat_target_g'] as int?) ?? 70,
        calories: (j['calories_target'] as int?) ?? 2270,
        waterMl: (j['water_target_ml'] as int?) ?? 3000,
      );
}

/// يوم ملتزم = بروتين ≥ 90% من الهدف، والسعرات ضمن ±10% من الهدف.
/// (نفس القاعدة في السيرفر backend/app/sql.py)
bool isAdherentDay(NutritionLog l, NutritionTargets t) =>
    l.proteinG >= t.proteinG * 0.9 &&
    l.calories >= t.calories * 0.9 &&
    l.calories <= t.calories * 1.1;

/// كوب = 250 مل
const waterCupMl = 250;
const waterMaxMl = 6000;
