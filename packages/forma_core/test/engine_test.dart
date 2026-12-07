import 'package:flutter_test/flutter_test.dart';
import 'package:forma_core/forma_core.dart';

void main() {
  test('primary 1.0x / secondary 0.5x', () {
    final r = analyzeWeek([const WorkItem(sets: 4, primary: ['chest'], secondary: ['triceps'])]);
    expect(r['chest']!.direct, 4);
    expect(r['triceps']!.indirect, 2);
  });

  test('status bands', () {
    MuscleStatus st(int s) => analyzeWeek([WorkItem(sets: s, primary: const ['chest'])])['chest']!.status;
    expect(st(7), MuscleStatus.low);
    expect(st(9), MuscleStatus.belowOptimal);
    expect(st(10), MuscleStatus.optimal);
    expect(st(16), MuscleStatus.optimal);
    expect(st(18), MuscleStatus.aboveOptimal);
    expect(st(19), MuscleStatus.overload);
  });

  test('overlap warning', () {
    final r = analyzeWeek(const [
      WorkItem(sets: 12, primary: ['chest'], secondary: ['triceps']),
      WorkItem(sets: 4, primary: ['triceps']),
    ]);
    expect(r['triceps']!.overlapWarning, isTrue);
  });

  test('billing', () {
    expect(monthlyFeeSar(10), 250);
    expect(monthlyFeeSar(11), 270);
    expect(commissionRatePct(11), 15);
    expect(commissionRatePct(12), 20);
    expect(commissionRatePct(25), 25);
    expect(commissionRatePct(3, locked25: true), 25);
  });

  test('dictation parser', () {
    final r = parseDictation('بنش برس ٤ جولات 8 الى 10 تكرار 80 كيلو', demoExercises);
    expect(r.exercise?.id, 'e1');
    expect(r.sets, 4);
    expect(r.reps, '8-10');
    expect(r.weightKg, 80);
    final r2 = parseDictation('سكوات خمس جولات 6 تكرار', demoExercises);
    expect(r2.exercise?.id, 'e9');
    expect(r2.sets, 5);
    expect(r2.weightKg, isNull);
  });

  test('inbody ocr parse', () {
    final s = parseInBodyText('Weight 85.7 kg\nSkeletal Muscle Mass (SMM) 37.0\nPercent Body Fat (PBF) 21.9 %');
    expect(s.weightKg, 85.7);
    expect(s.muscleMassKg, 37.0);
    expect(s.bodyFatPct, 21.9);
  });

  test('nutrition', () {
    final l = NutritionLog(proteinG: 150, carbsG: 250, fatG: 70);
    expect(l.calories, 150 * 4 + 250 * 4 + 70 * 9);
    expect(isAdherentDay(l, const NutritionTargets(proteinG: 160, calories: 2270)), isTrue);
    l.caloriesOverride = 3000;
    expect(isAdherentDay(l, const NutritionTargets(proteinG: 160, calories: 2270)), isFalse);
  });

  test('AccessStatus: بيانات حسابي + الأيام المتبقية', () {
    final st = AccessStatus.fromJson({
      'active': true,
      'access_ends_on': '2026-12-31',
      'coach_name': 'سعد',
      'full_name': 'علي',
      'phone': '0500000000',
      'gender': 'male',
      'sessions_used': 3,
      'sessions_total': 12,
      'joined_at': '2026-12-01',
    });
    expect(st.fullName, 'علي');
    expect(st.sessionsTotal, 12);
    expect(st.daysLeft(DateTime(2026, 12, 7, 22)), 24);
    expect(AccessStatus.fromJson({'active': false}).daysLeft(DateTime(2026)), isNull);
    expect(termsAr.length, greaterThan(5));
  });
}
