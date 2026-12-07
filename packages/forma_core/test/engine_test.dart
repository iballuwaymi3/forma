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
}
