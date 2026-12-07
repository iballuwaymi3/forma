import 'models.dart';

/// بيانات تجريبية تُستخدم إذا ما كان فيه API_URL، عشان تشغّل التطبيق وتشوف الشاشات فوراً.
class DemoData {
  DemoData._();

  static const dashboard = CoachDashboardData(
    activeTrainees: 12,
    estimatedInvoiceSar: 290,
    trainees: [
      TraineeCard(id: 't1', fullName: 'عبدالله', readiness: 42, sessionsUsed: 9, sessionsTotal: 12,
          nutritionWeekPct: 57, hasActiveInjury: true),
      TraineeCard(id: 't2', fullName: 'سارة', readiness: 63, sessionsUsed: 4, sessionsTotal: 12,
          nutritionWeekPct: 86, hasActiveInjury: false),
      TraineeCard(id: 't3', fullName: 'فيصل', readiness: 88, sessionsUsed: 6, sessionsTotal: 8,
          nutritionWeekPct: 100, hasActiveInjury: false),
      TraineeCard(id: 't4', fullName: 'نورة', readiness: null, sessionsUsed: 1, sessionsTotal: 12,
          nutritionWeekPct: 29, hasActiveInjury: false),
    ],
  );

  static const muscles = [
    MuscleRow(muscle: 'chest', direct: 12, indirect: 0, effective: 12, status: 'optimal',
        overlapWarning: false, messagesAr: ['نطاق نمو متوازن ومثالي']),
    MuscleRow(muscle: 'triceps', direct: 4, indirect: 6, effective: 10, status: 'optimal',
        overlapWarning: true,
        messagesAr: ['نطاق نمو متوازن ومثالي', 'تداخل: أغلب التحفيز غير مباشر، أضف تمريناً مباشراً']),
    MuscleRow(muscle: 'quads', direct: 20, indirect: 0, effective: 20, status: 'overload',
        overlapWarning: false, messagesAr: ['حمل زائد: فوق 18 جولة فعّالة، خطر إجهاد مفصلي']),
    MuscleRow(muscle: 'rear_delts', direct: 0, indirect: 3, effective: 3, status: 'low',
        overlapWarning: true, messagesAr: ['نقص حجم: أقل من 8 جولات (المثالي 10–16)']),
  ];
}
