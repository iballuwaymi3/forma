/// الدعوات ووضع الأرشيف
class Invite {
  const Invite(this.code, this.expiresAt, this.accessDays);
  final String code;
  final DateTime expiresAt;
  final int? accessDays; // null = مفتوح

  String get shareTextAr =>
      'انضم لي في تطبيق FORMA 💪\nكود الدعوة: $code\n(الكود صالح 7 أيام ويستخدم مرة وحدة)';
}

class AccessStatus {
  const AccessStatus({required this.active, this.accessEndsOn, this.endedAt, this.coachName});
  final bool active;
  final DateTime? accessEndsOn;
  final DateTime? endedAt;
  final String? coachName;

  factory AccessStatus.fromJson(Map<String, dynamic> j) => AccessStatus(
        active: j['active'] as bool,
        accessEndsOn: j['access_ends_on'] == null ? null : DateTime.parse(j['access_ends_on'] as String),
        endedAt: j['ended_at'] == null ? null : DateTime.parse(j['ended_at'] as String),
        coachName: j['coach_name'] as String?,
      );
}

class ArchivedTrainee {
  const ArchivedTrainee({required this.id, required this.fullName, this.endedOn,
      this.sessionsUsed = 0, this.sessionsTotal = 0});
  final String id;
  final String fullName;
  final DateTime? endedOn;
  final int sessionsUsed;
  final int sessionsTotal;

  factory ArchivedTrainee.fromJson(Map<String, dynamic> j) => ArchivedTrainee(
        id: j['id'] as String,
        fullName: j['full_name'] as String,
        endedOn: j['ended_on'] == null ? null : DateTime.parse(j['ended_on'] as String),
        sessionsUsed: j['sessions_used'] as int,
        sessionsTotal: j['sessions_total'] as int,
      );
}

String formatDateAr(DateTime d) => '${d.year}/${d.month}/${d.day}';

/// شريط يظهر للمتدرب لما يكون اشتراكه منتهي
const archiveBannerAr = 'انتهى اشتراكك مع الكابتن. تقدر تشوف أرشيفك بس، وما تقدر تسجّل شي جديد.';
