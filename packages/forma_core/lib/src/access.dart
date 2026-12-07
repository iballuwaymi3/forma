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
  const AccessStatus({
    required this.active,
    this.accessEndsOn,
    this.endedAt,
    this.coachName,
    this.fullName,
    this.email,
    this.phone,
    this.gender,
    this.birthDate,
    this.goals,
    this.sessionsUsed = 0,
    this.sessionsTotal = 0,
    this.joinedAt,
  });
  final bool active;
  final DateTime? accessEndsOn;
  final DateTime? endedAt;
  final String? coachName;
  // بيانات المتدرب (صفحة حسابي)
  final String? fullName;
  final String? email;
  final String? phone;
  final String? gender; // male / female
  final DateTime? birthDate;
  final String? goals;
  final int sessionsUsed;
  final int sessionsTotal;
  final DateTime? joinedAt;

  static DateTime? _d(Object? v) => v == null ? null : DateTime.parse(v as String);

  factory AccessStatus.fromJson(Map<String, dynamic> j) => AccessStatus(
        active: j['active'] as bool,
        accessEndsOn: _d(j['access_ends_on']),
        endedAt: _d(j['ended_at']),
        coachName: j['coach_name'] as String?,
        fullName: j['full_name'] as String?,
        email: j['email'] as String?,
        phone: j['phone'] as String?,
        gender: j['gender'] as String?,
        birthDate: _d(j['birth_date']),
        goals: j['goals'] as String?,
        sessionsUsed: (j['sessions_used'] as num?)?.toInt() ?? 0,
        sessionsTotal: (j['sessions_total'] as num?)?.toInt() ?? 0,
        joinedAt: _d(j['joined_at']),
      );

  /// كم يوم باقي على نهاية الاشتراك (null = مفتوح)
  int? daysLeft(DateTime today) {
    final e = accessEndsOn;
    if (e == null) return null;
    final t = DateTime(today.year, today.month, today.day);
    return DateTime(e.year, e.month, e.day).difference(t).inDays;
  }
}

/// بيانات تجريبية لصفحة حسابي (بدون سيرفر)
AccessStatus demoStatus({required bool archived}) {
  final now = DateTime.now();
  return AccessStatus(
    active: !archived,
    accessEndsOn: archived ? now.subtract(const Duration(days: 3)) : now.add(const Duration(days: 24)),
    coachName: 'كابتن سعد',
    fullName: 'متدرب تجريبي',
    phone: '05xxxxxxxx',
    gender: 'male',
    goals: 'نزول دهون وبناء عضل',
    sessionsUsed: 9,
    sessionsTotal: 12,
    joinedAt: now.subtract(const Duration(days: 40)),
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
