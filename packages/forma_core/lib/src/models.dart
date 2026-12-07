class TraineeCard {
  const TraineeCard({
    required this.id,
    required this.fullName,
    required this.readiness,
    required this.sessionsUsed,
    required this.sessionsTotal,
    required this.nutritionWeekPct,
    required this.hasActiveInjury,
  });

  final String id;
  final String fullName;
  final int? readiness;
  final int sessionsUsed;
  final int sessionsTotal;
  final int nutritionWeekPct;
  final bool hasActiveInjury;

  bool get needsAttention => hasActiveInjury || (readiness != null && readiness! < 50);

  factory TraineeCard.fromJson(Map<String, dynamic> j) => TraineeCard(
        id: j['id'] as String,
        fullName: j['full_name'] as String,
        readiness: j['readiness'] as int?,
        sessionsUsed: j['sessions_used'] as int,
        sessionsTotal: j['sessions_total'] as int,
        nutritionWeekPct: j['nutrition_week_pct'] as int,
        hasActiveInjury: j['has_active_injury'] as bool,
      );
}

class CoachDashboardData {
  const CoachDashboardData({
    required this.activeTrainees,
    required this.estimatedInvoiceSar,
    required this.trainees,
  });

  final int activeTrainees;
  final double estimatedInvoiceSar;
  final List<TraineeCard> trainees;

  factory CoachDashboardData.fromJson(Map<String, dynamic> j) => CoachDashboardData(
        activeTrainees: j['active_trainees'] as int,
        // FastAPI يرسل Decimal كنص
        estimatedInvoiceSar: double.parse(j['estimated_invoice_sar'].toString()),
        trainees: (j['trainees'] as List)
            .map((e) => TraineeCard.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class MuscleRow {
  const MuscleRow({
    required this.muscle,
    required this.direct,
    required this.indirect,
    required this.effective,
    required this.status,
    required this.overlapWarning,
    required this.messagesAr,
  });

  final String muscle;
  final double direct;
  final double indirect;
  final double effective;
  final String status;
  final bool overlapWarning;
  final List<String> messagesAr;

  factory MuscleRow.fromJson(Map<String, dynamic> j) => MuscleRow(
        muscle: j['muscle'] as String,
        direct: (j['direct'] as num).toDouble(),
        indirect: (j['indirect'] as num).toDouble(),
        effective: (j['effective'] as num).toDouble(),
        status: j['status'] as String,
        overlapWarning: j['overlap_warning'] as bool,
        messagesAr: (j['messages_ar'] as List).cast<String>(),
      );
}
