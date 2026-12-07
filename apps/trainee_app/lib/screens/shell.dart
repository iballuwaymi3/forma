import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'coach_screen.dart';
import 'progress_screen.dart';
import 'today_screen.dart';
import 'workout_screen.dart';

/// حالة مشتركة بين التبويبات (الجاهزية + البرنامج) عشان المساعد الصوتي يعرف سياق اليوم.
class TraineeState extends ChangeNotifier {
  int? readiness;
  double? sleepHours;
  double? hrvMs;
  NutritionTargets targets = const NutritionTargets();
  NutritionLog today = NutritionLog();
  List<ProgramItem> program = demoProgram();
  bool female = false;

  int get todayIndex => DateTime.now().weekday % 7; // الأحد = 0

  List<ProgramItem> get todayItems {
    final t = program.where((p) => p.dayIndex == todayIndex).toList();
    return t.isNotEmpty ? t : program.where((p) => p.dayIndex == program.first.dayIndex).toList();
  }

  void update() => notifyListeners();
}

class TraineeShell extends StatefulWidget {
  const TraineeShell({super.key, this.api});
  final FormaApi? api;

  @override
  State<TraineeShell> createState() => _TraineeShellState();
}

class _TraineeShellState extends State<TraineeShell> {
  final _state = TraineeState();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _loadLive();
  }

  Future<void> _loadLive() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) return;
    try {
      _state.program = await api.myProgram();
      _state.targets = await api.myTargets();
      _state.update();
    } catch (_) {
      // نبقى على البيانات التجريبية إذا فشل التحميل
    }
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(api: widget.api, state: _state),
      WorkoutScreen(state: _state),
      ProgressScreen(api: widget.api),
      CoachScreen(api: widget.api, state: _state),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: FormaColors.card,
        indicatorColor: FormaColors.emerald.withValues(alpha: 0.25),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'اليوم'),
          NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'تماريني'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'تطوري'),
          NavigationDestination(
              icon: Icon(Icons.support_agent_outlined), selectedIcon: Icon(Icons.support_agent), label: 'الكابتن'),
        ],
      ),
    );
  }
}
