import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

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

  /// true = انتهى الاشتراك: عرض فقط بدون تسجيل أو تواصل
  bool archived = false;

  int get todayIndex => DateTime.now().weekday % 7; // الأحد = 0

  List<ProgramItem> get todayItems {
    final t = program.where((p) => p.dayIndex == todayIndex).toList();
    return t.isNotEmpty ? t : program.where((p) => p.dayIndex == program.first.dayIndex).toList();
  }

  void update() => notifyListeners();
}

class TraineeShell extends StatefulWidget {
  const TraineeShell({super.key, this.api, this.archived = false});
  final FormaApi? api;
  final bool archived;

  @override
  State<TraineeShell> createState() => _TraineeShellState();
}

class _TraineeShellState extends State<TraineeShell> {
  final _state = TraineeState();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _state.archived = widget.archived;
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
      ProgressScreen(api: widget.api, archived: _state.archived),
    ];
    return Scaffold(
      body: Column(children: [
        if (_state.archived)
          Material(
            color: FormaColors.amber.withValues(alpha: 0.18),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(children: [
                  const Icon(Icons.inventory_2_outlined, color: FormaColors.amber),
                  const SizedBox(width: 10),
                  const Expanded(child: Text(archiveBannerAr, style: TextStyle(color: FormaColors.amber))),
                ]),
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _state.archived,
            child: IndexedStack(index: _tab, children: pages),
          ),
        ),
      ]),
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
        ],
      ),
    );
  }
}
