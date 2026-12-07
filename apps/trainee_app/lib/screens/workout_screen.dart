import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'coach_button.dart';
import 'shell.dart';

const _days = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];

/// تمارين اليوم: تعليم الإنجاز + فتح الفيديو وتعليمات الأمان
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, this.api, required this.state});
  final FormaApi? api;
  final TraineeState state;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  int? _day;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = widget.state;
        final days = s.program.map((p) => p.dayIndex).toSet().toList()..sort();
        final selected = _day ?? (s.todayItems.isNotEmpty ? s.todayItems.first.dayIndex : (days.firstOrNull ?? 0));
        final items = s.program.where((p) => p.dayIndex == selected).toList();
        final done = items.where((i) => i.done).length;
        return Scaffold(
          appBar: AppBar(
              title: const Text('تماريني'), actions: coachActions(context, api: widget.api, state: widget.state)),
          body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: days
                    .map((d) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(d == s.todayIndex ? '${_days[d]} (اليوم)' : _days[d]),
                            selected: d == selected,
                            onSelected: (_) => setState(() => _day = d),
                          ),
                        ))
                    .toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(children: [
                Text('أنجزت $done من ${items.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 12),
                Expanded(
                  child: LinearProgressIndicator(
                    value: items.isEmpty ? 0 : done / items.length,
                    minHeight: 6,
                    color: FormaColors.emerald,
                    backgroundColor: FormaColors.cardRaised,
                  ),
                ),
              ]),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('ما فيه تمارين لهذا اليوم', textAlign: TextAlign.center),
              ),
            ...items.map((p) => Card(
                  child: ListTile(
                    leading: Checkbox(
                      value: p.done,
                      activeColor: FormaColors.emerald,
                      onChanged: s.archived
                          ? null
                          : (v) {
                              p.done = v ?? false;
                              s.update();
                            },
                    ),
                    title: Text(p.exercise.nameAr,
                        style: TextStyle(decoration: p.done ? TextDecoration.lineThrough : null)),
                    subtitle: Text(
                      '${p.summaryAr}\n${p.exercise.primary.map((m) => muscleNamesAr[m] ?? m).join('، ')}',
                      style: const TextStyle(color: FormaColors.textSecondary),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.play_circle_fill, color: FormaColors.emerald, size: 32),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => ExerciseDetailScreen(exercise: p.exercise, item: p, female: s.female))),
                  ),
                )),
          ]),
        );
      },
    );
  }
}
