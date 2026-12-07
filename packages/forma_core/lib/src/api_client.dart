import 'package:dio/dio.dart';

import 'access.dart';
import 'exercises.dart';
import 'models.dart';
import 'nutrition.dart';
import 'progress.dart';

class CallToken {
  const CallToken(this.url, this.token, this.room);
  final String url;
  final String token;
  final String room;
}

class FormaApi {
  FormaApi({required String baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
        ));

  final Dio _dio;
  String? _token;

  bool get isLoggedIn => _token != null;

  /// تسجيل الخروج (يمسح التوكن من الذاكرة)
  void logout() => _token = null;
  String get baseUrl => _dio.options.baseUrl;

  Options get _auth => Options(headers: {'Authorization': 'Bearer $_token'});

  Future<String> login(String login, String password) async {
    final r = await _dio.post<Map<String, dynamic>>('/auth/login',
        data: {'login': login, 'password': password});
    _token = r.data!['access_token'] as String;
    return r.data!['role'] as String;
  }

  /// انضمام متدرب جديد بكود دعوة من الكابتن
  Future<void> join({required String code, required String fullName, required String login,
      required String password, required String gender}) async {
    final r = await _dio.post<Map<String, dynamic>>('/auth/join', data: {
      'code': code,
      'full_name': fullName,
      'login': login,
      'password': password,
      'gender': gender,
    });
    _token = r.data!['access_token'] as String;
  }

  // ───── Shared ─────
  Future<List<Exercise>> exercises() async {
    final r = await _dio.get<List<dynamic>>('/exercises', options: _auth);
    return r.data!.map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CallToken> callToken(String traineeId) async {
    final r = await _dio.post<Map<String, dynamic>>('/calls/$traineeId/token', options: _auth);
    final d = r.data!;
    return CallToken(d['url'] as String, d['token'] as String, d['room'] as String);
  }

  static List<ProgramItem> _program(List<dynamic> data) => data.map((e) {
        final j = e as Map<String, dynamic>;
        return ProgramItem(
          id: j['id'] as String,
          exercise: Exercise.fromJson(j['exercise'] as Map<String, dynamic>),
          sets: j['sets'] as int,
          reps: j['reps'] as String,
          weightKg: (j['weight_kg'] as num?)?.toDouble(),
          dayIndex: j['day_index'] as int,
          done: (j['done'] as bool?) ?? false,
        );
      }).toList();

  // ───── Coach ─────
  Future<CoachDashboardData> coachDashboard() async {
    final r = await _dio.get<Map<String, dynamic>>('/coach/dashboard', options: _auth);
    return CoachDashboardData.fromJson(r.data!);
  }

  Future<List<ProgramItem>> traineeProgram(String traineeId) async {
    final r = await _dio.get<List<dynamic>>('/coach/trainees/$traineeId/program', options: _auth);
    return _program(r.data!);
  }

  Future<void> addProgramItem(String traineeId, ProgramItem item) async {
    await _dio.post<void>('/coach/trainees/$traineeId/program/items', options: _auth, data: {
      'exercise_id': item.exercise.id,
      'sets': item.sets,
      'reps': item.reps,
      'weight_kg': item.weightKg,
      'day_index': item.dayIndex,
    });
  }

  Future<List<InBodyScan>> traineeInBody(String traineeId) async {
    final r = await _dio.get<List<dynamic>>('/coach/trainees/$traineeId/inbody', options: _auth);
    return r.data!.map((e) => InBodyScan.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<ProgressPhoto>> traineePhotos(String traineeId) async {
    final r = await _dio.get<List<dynamic>>('/coach/trainees/$traineeId/photos', options: _auth);
    return r.data!.map((e) => ProgressPhoto.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Map<String, dynamic>>> autoDeload(String traineeId, {required bool apply}) async {
    final r = await _dio.post<List<dynamic>>('/coach/trainees/$traineeId/auto-deload',
        queryParameters: {'apply': apply}, options: _auth);
    return r.data!.cast<Map<String, dynamic>>();
  }

  Future<Invite> createInvite({int? accessDays}) async {
    final r = await _dio.post<Map<String, dynamic>>('/coach/invites',
        options: _auth, data: {'access_days': accessDays});
    return Invite(r.data!['code'] as String, DateTime.parse(r.data!['expires_at'] as String), accessDays);
  }

  Future<List<ArchivedTrainee>> archivedTrainees() async {
    final r = await _dio.get<List<dynamic>>('/coach/trainees/archived', options: _auth);
    return r.data!.map((e) => ArchivedTrainee.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> endTrainee(String traineeId) =>
      _dio.post<void>('/coach/trainees/$traineeId/end', options: _auth);

  Future<void> reactivateTrainee(String traineeId, {int? accessDays}) =>
      _dio.post<void>('/coach/trainees/$traineeId/reactivate', options: _auth, data: {'access_days': accessDays});

  // ───── Trainee ─────
  Future<AccessStatus> myStatus() async {
    final r = await _dio.get<Map<String, dynamic>>('/trainee/status', options: _auth);
    return AccessStatus.fromJson(r.data!);
  }

  Future<List<ProgramItem>> myProgram() async {
    final r = await _dio.get<List<dynamic>>('/trainee/program', options: _auth);
    return _program(r.data!);
  }

  Future<NutritionTargets> myTargets() async {
    final r = await _dio.get<Map<String, dynamic>>('/trainee/targets', options: _auth);
    return NutritionTargets.fromJson(r.data!);
  }

  Future<void> logReadiness({required DateTime date, required int score, required String source,
      double? sleepHours, double? hrvMs}) async {
    await _dio.put<void>('/trainee/readiness', options: _auth, data: {
      'log_date': _d(date),
      'score': score,
      'source': source,
      'sleep_hours': sleepHours,
      'hrv_ms': hrvMs,
    });
  }

  Future<void> logNutrition(DateTime date, NutritionLog log) async {
    await _dio.put<void>('/trainee/nutrition', options: _auth, data: log.toJson(date));
  }

  Future<void> uploadPhoto({required String angle, required String filePath, required bool faceBlurred}) async {
    await _dio.post<void>('/trainee/photos',
        options: _auth,
        data: FormData.fromMap({
          'angle': angle,
          'face_blurred': faceBlurred.toString(),
          'file': await MultipartFile.fromFile(filePath, filename: '$angle.jpg'),
        }));
  }

  Future<void> saveInBody(InBodyScan s) async {
    await _dio.post<void>('/trainee/inbody', options: _auth, data: {
      'scanned_on': _d(s.date),
      'weight_kg': s.weightKg,
      'muscle_mass_kg': s.muscleMassKg,
      'body_fat_pct': s.bodyFatPct,
    });
  }

  /// المساعد الصوتي عبر Gemini في السيرفر
  Future<String> askAssistant(String question) async {
    final r = await _dio.post<Map<String, dynamic>>('/ai/assistant',
        options: _auth, data: {'question': question});
    return r.data!['answer'] as String;
  }

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
