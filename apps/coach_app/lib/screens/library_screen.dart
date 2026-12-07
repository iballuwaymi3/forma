import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

/// مكتبة التمارين: بحث + تصفية حسب العضلة + فيديو رجالي/نسائي
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.api});
  final FormaApi? api;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<Exercise>> _future = _load();
  String _query = '';
  String? _muscle;

  Future<List<Exercise>> _load() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) return demoExercises;
    return api.exercises();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة التمارين')),
      body: FutureBuilder<List<Exercise>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
                child: TextButton(
                    onPressed: () => setState(() => _future = _load()), child: const Text('تعذّر التحميل، أعد المحاولة')));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final q = normalizeArabic(_query);
          final list = snap.data!.where((e) {
            final okMuscle = _muscle == null || e.primary.contains(_muscle) || e.secondary.contains(_muscle);
            final okQuery = q.isEmpty ||
                normalizeArabic(e.nameAr).contains(q) ||
                e.nameEn.toLowerCase().contains(q);
            return okMuscle && okQuery;
          }).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث عن تمرين'),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                        label: const Text('الكل'),
                        selected: _muscle == null,
                        onSelected: (_) => setState(() => _muscle = null)),
                  ),
                  ...muscleNamesAr.entries.map((m) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(m.value),
                          selected: _muscle == m.key,
                          onSelected: (_) => setState(() => _muscle = m.key),
                        ),
                      )),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: list
                    .map((e) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.play_circle_fill, color: FormaColors.emerald, size: 36),
                            title: Text(e.nameAr),
                            subtitle: Text(
                              '${e.nameEn} · ${e.primary.map((m) => muscleNamesAr[m] ?? m).join('، ')}',
                              style: const TextStyle(color: FormaColors.textSecondary),
                            ),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => ExerciseDetailScreen(exercise: e))),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
