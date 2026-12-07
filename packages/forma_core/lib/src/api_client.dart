import 'package:dio/dio.dart';

import 'models.dart';

class FormaApi {
  FormaApi({required String baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
        ));

  final Dio _dio;
  String? _token;

  bool get isLoggedIn => _token != null;

  Options get _auth => Options(headers: {'Authorization': 'Bearer $_token'});

  Future<String> login(String login, String password) async {
    final r = await _dio.post<Map<String, dynamic>>('/auth/login',
        data: {'login': login, 'password': password});
    _token = r.data!['access_token'] as String;
    return r.data!['role'] as String;
  }

  // ───── Coach ─────
  Future<CoachDashboardData> coachDashboard() async {
    final r = await _dio.get<Map<String, dynamic>>('/coach/dashboard', options: _auth);
    return CoachDashboardData.fromJson(r.data!);
  }

  Future<List<MuscleRow>> muscles(String traineeId) async {
    final r = await _dio.get<List<dynamic>>('/coach/trainees/$traineeId/muscles', options: _auth);
    return r.data!.map((e) => MuscleRow.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Map<String, dynamic>>> autoDeload(String traineeId, {required bool apply}) async {
    final r = await _dio.post<List<dynamic>>('/coach/trainees/$traineeId/auto-deload',
        queryParameters: {'apply': apply}, options: _auth);
    return r.data!.cast<Map<String, dynamic>>();
  }

  // ───── Trainee ─────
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

  Future<void> logNutrition({required DateTime date, required bool protein,
      required bool calories, required bool water}) async {
    await _dio.put<void>('/trainee/nutrition', options: _auth, data: {
      'log_date': _d(date),
      'protein_ok': protein,
      'calories_ok': calories,
      'water_ok': water,
    });
  }

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
