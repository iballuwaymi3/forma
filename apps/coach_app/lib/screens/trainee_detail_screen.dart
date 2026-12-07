import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'access_screens.dart';

class TraineeDetailScreen extends StatefulWidget {
  const TraineeDetailScreen({super.key, required this.trainee, this.api, this.archived = false});
  final TraineeCard trainee;
  final FormaApi? api;

  /// true = اشتراكه منتهي: عرض فقط
  final bool archived;

  @override
  State<TraineeDetailScreen> createState() => _TraineeDetailScreenState();
}

class _TraineeDetailScreenState extends State<TraineeDetailScreen> {
  List<ProgramItem>? _program;
  List<Exercise> _catalog = demoExercises;
  List<InBodyScan> _inbody = const [];
  List<ProgressPhoto> _photos = const [];
  String? _error;

  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (_live) {
        final api = widget.api!;
        final results = await Future.wait([
          api.traineeProgram(widget.trainee.id),
          api.exercises(),
          api.traineeInBody(widget.trainee.id),
          api.traineePhotos(widget.trainee.id),
        ]);
        _program = results[0] as List<ProgramItem>;
        _catalog = results[1] as List<Exercise>;
        _inbody = results[2] as List<InBodyScan>;
        _photos = results[3] as List<ProgressPhoto>;
      } else {
        _program = demoProgram();
        _inbody = demoInBody;
      }
    } catch (e) {
      _error = '$e';
    }
    if (mounted) setState(() {});
  }

  Future<void> _addItem(ProgramItem item) async {
    if (_live) await widget.api!.addProgramItem(widget.trainee.id, item);
    setState(() => _program!.add(item));
  }

  Future<void> _deload() async {
    if (!_live) {
      // في الوضع التجريبي نطبّق نفس قاعدة السيرفر محلياً على البرنامج
      setState(() {
        for (final p in _program!) {
          p.sets = p.sets * 6 ~/ 10 < 1 ? 1 : p.sets * 6 ~/ 10;
          if (p.weightKg != null) p.weightKg = (p.weightKg! * 0.9 * 2).round() / 2;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم التخفيف: الجولات ×0.6 والأوزان ×0.9 (تجريبي)')));
      return;
    }
    final api = widget.api!;
    final preview = await api.autoDeload(widget.trainee.id, apply: false);
    if (!mounted) return;
    if (preview.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ما فيه شي يحتاج تخفيف اليوم')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تأكيد التخفيف التلقائي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: preview
              .map((p) => Text('جولات ${p['sets_before']} ← ${p['sets_after']} · '
                  'وزن ${p['weight_before'] ?? '-'} ← ${p['weight_after'] ?? '-'}'))
              .toList(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نفّذ')),
        ],
      ),
    );
    if (ok == true) {
      await api.autoDeload(widget.trainee.id, apply: true);
      await _load();
    }
  }

  Future<void> _endSubscription() async {
    final t = widget.trainee;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('إنهاء اشتراك ${t.fullName}؟'),
        content: const Text(
            'بيتحوّل للأرشيف: يشوف تاريخه بس، وما يقدر يسجّل جديد ولا يتصل فيك ولا يوصله برنامج جديد. '
            'ويطلع من فاتورتك الشهرية. تقدر ترجعه من الأرشيف متى ما بغيت.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FormaColors.danger),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (_live) {
        await widget.api!.endTrainee(t.id);
      } else {
        DemoAccess.ended.add(t.id);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر إنهاء الاشتراك')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trainee;
    final ro = widget.archived;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(ro ? '${t.fullName} (أرشيف)' : t.fullName),
          actions: [
            if (!ro)
            IconButton(
              tooltip: 'مكالمة',
              icon: const Icon(Icons.videocam, color: FormaColors.emerald),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => CallScreen(api: widget.api, traineeId: t.id, peerName: t.fullName))),
            ),
            if (!ro)
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'end') _endSubscription();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'end', child: Text('إنهاء الاشتراك (أرشفة)')),
                ],
              ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [Tab(text: 'العضلات'), Tab(text: 'البرنامج'), Tab(text: 'التغذية'), Tab(text: 'التطور')],
          ),
        ),
        body: _error != null
            ? Center(child: Text('خطأ: $_error'))
            : _program == null
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(children: [
                    _MusclesTab(trainee: t, program: _program!, onDeload: _deload, readOnly: ro),
                    _ProgramTab(program: _program!, catalog: _catalog, onAdd: _addItem, readOnly: ro),
                    _NutritionTab(trainee: t),
                    _ProgressTab(inbody: _inbody, photos: _photos),
                  ]),
      ),
    );
  }
}

// ───────────────────────── العضلات ─────────────────────────
class _MusclesTab extends StatelessWidget {
  const _MusclesTab({required this.trainee, required this.program, required this.onDeload, this.readOnly = false});
  final TraineeCard trainee;
  final List<ProgramItem> program;
  final VoidCallback onDeload;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final vols = analyzeWeek(toWorkItems(program)).values.toList()
      ..sort((a, b) => b.effective.compareTo(a.effective));
    return ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
      Card(
        child: ListTile(
          leading: ReadinessBadge(score: trainee.readiness),
          title: Text(trainee.hasActiveInjury ? 'عنده إصابة نشطة' : 'لا توجد إصابات'),
          subtitle: Text('الحصص ${trainee.sessionsUsed}/${trainee.sessionsTotal}'),
          trailing: trainee.needsAttention && !readOnly
              ? FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: FormaColors.danger),
                  onPressed: onDeload,
                  icon: const Icon(Icons.trending_down),
                  label: const Text('تخفيف'),
                )
              : null,
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text('الجولات الأسبوعية (المثالي 10–16 جولة فعّالة)',
            style: TextStyle(color: FormaColors.textSecondary)),
      ),
      ...vols.map((v) => MuscleCard(volume: v)),
    ]);
  }
}

// ───────────────────────── البرنامج + الإملاء الصوتي ─────────────────────────
const _days = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];

class _ProgramTab extends StatelessWidget {
  const _ProgramTab({required this.program, required this.catalog, required this.onAdd, this.readOnly = false});
  final List<ProgramItem> program;
  final List<Exercise> catalog;
  final Future<void> Function(ProgramItem) onAdd;
  final bool readOnly;

  Future<void> _openAdd(BuildContext context) async {
    final item = await showModalBottomSheet<ProgramItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FormaColors.card,
      builder: (_) => _AddItemSheet(catalog: catalog),
    );
    if (item != null) await onAdd(item);
  }

  @override
  Widget build(BuildContext context) {
    final byDay = <int, List<ProgramItem>>{};
    for (final p in program) {
      byDay.putIfAbsent(p.dayIndex, () => []).add(p);
    }
    final days = byDay.keys.toList()..sort();
    return Scaffold(
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openAdd(context),
              icon: const Icon(Icons.mic),
              label: const Text('أضف تمرين'),
            ),
      body: ListView(padding: const EdgeInsets.only(bottom: 96, top: 8), children: [
        for (final d in days) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(_days[d], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          ...byDay[d]!.map((p) => Card(
                child: ListTile(
                  title: Text(p.exercise.nameAr),
                  subtitle: Text(p.summaryAr, style: const TextStyle(color: FormaColors.textSecondary)),
                  trailing: const Icon(Icons.play_circle_outline),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => ExerciseDetailScreen(exercise: p.exercise, item: p))),
                ),
              )),
        ],
      ]),
    );
  }
}

class _AddItemSheet extends StatefulWidget {
  const _AddItemSheet({required this.catalog});
  final List<Exercise> catalog;

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  Exercise? _exercise;
  final _sets = TextEditingController(text: '3');
  final _reps = TextEditingController(text: '10');
  final _weight = TextEditingController();
  int _day = 0;
  String? _heard;

  @override
  void dispose() {
    _sets.dispose();
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  void _applyVoice(String text) {
    final r = parseDictation(text, widget.catalog);
    setState(() {
      _heard = text;
      if (r.exercise != null) _exercise = r.exercise;
      if (r.sets != null) _sets.text = '${r.sets}';
      if (r.reps != null) _reps.text = r.reps!;
      if (r.weightKg != null) _weight.text = '${r.weightKg}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('إضافة تمرين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('قل مثلاً: "بنش برس 4 جولات 10 تكرار 80 كيلو"',
              style: TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 12),
          Center(child: VoiceInputButton(onText: _applyVoice, label: 'إملاء صوتي')),
          if (_heard != null && _exercise == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('ما عرفت اسم التمرين، اختره من القائمة', style: TextStyle(color: FormaColors.amber)),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Exercise>(
            value: _exercise,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'التمرين'),
            items: widget.catalog.map((e) => DropdownMenuItem(value: e, child: Text(e.nameAr))).toList(),
            onChanged: (e) => setState(() => _exercise = e),
          ),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: _sets,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'الجولات'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _reps, decoration: const InputDecoration(labelText: 'التكرارات'))),
            const SizedBox(width: 8),
            Expanded(
                child: TextField(
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'الوزن كغ'))),
          ]),
          DropdownButtonFormField<int>(
            value: _day,
            decoration: const InputDecoration(labelText: 'اليوم'),
            items: [for (var i = 0; i < 7; i++) DropdownMenuItem(value: i, child: Text(_days[i]))],
            onChanged: (v) => setState(() => _day = v ?? 0),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _exercise == null
                ? null
                : () {
                    final sets = int.tryParse(_sets.text.trim()) ?? 3;
                    Navigator.pop(
                      context,
                      ProgramItem(
                        exercise: _exercise!,
                        sets: sets < 1 ? 1 : sets,
                        reps: _reps.text.trim().isEmpty ? '10' : _reps.text.trim(),
                        weightKg: double.tryParse(_weight.text.trim()),
                        dayIndex: _day,
                      ),
                    );
                  },
            child: const Text('أضف للبرنامج'),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── التغذية ─────────────────────────
class _NutritionTab extends StatelessWidget {
  const _NutritionTab({required this.trainee});
  final TraineeCard trainee;

  @override
  Widget build(BuildContext context) {
    const targets = NutritionTargets();
    // بيانات تجريبية لآخر 7 أيام
    final week = [
      NutritionLog(proteinG: 165, carbsG: 240, fatG: 68, waterMl: 3250),
      NutritionLog(proteinG: 120, carbsG: 300, fatG: 90, waterMl: 2000),
      NutritionLog(proteinG: 158, carbsG: 255, fatG: 72, waterMl: 3000),
      NutritionLog(proteinG: 170, carbsG: 230, fatG: 65, waterMl: 3500),
      NutritionLog(proteinG: 140, carbsG: 280, fatG: 80, waterMl: 2500),
      NutritionLog(proteinG: 162, carbsG: 250, fatG: 70, waterMl: 3000),
      NutritionLog(proteinG: 150, carbsG: 260, fatG: 75, waterMl: 2750),
    ];
    final ok = week.where((l) => isAdherentDay(l, targets)).length;
    final now = DateTime.now();
    return ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
      Card(
        child: ListTile(
          title: Text('الالتزام: $ok من 7 أيام'),
          subtitle: Text(
            'الأهداف: بروتين ${targets.proteinG}غ · كارب ${targets.carbsG}غ · دهون ${targets.fatG}غ · '
            '${targets.calories} سعرة · ماء ${(targets.waterMl / 1000).toStringAsFixed(1)} لتر',
            style: const TextStyle(color: FormaColors.textSecondary),
          ),
        ),
      ),
      for (var i = 0; i < week.length; i++)
        Card(
          child: ListTile(
            leading: Icon(
              isAdherentDay(week[i], targets) ? Icons.check_circle : Icons.cancel,
              color: isAdherentDay(week[i], targets) ? FormaColors.emerald : FormaColors.danger,
            ),
            title: Text(_days[now.subtract(Duration(days: i)).weekday % 7]),
            subtitle: Text(
              'P ${week[i].proteinG} · C ${week[i].carbsG} · F ${week[i].fatG} · '
              '${week[i].calories} سعرة · ماء ${(week[i].waterMl / 1000).toStringAsFixed(2)} ل',
              style: const TextStyle(color: FormaColors.textSecondary),
            ),
          ),
        ),
    ]);
  }
}

// ───────────────────────── التطور: الصور + InBody ─────────────────────────
class _ProgressTab extends StatelessWidget {
  const _ProgressTab({required this.inbody, required this.photos});
  final List<InBodyScan> inbody;
  final List<ProgressPhoto> photos;

  @override
  Widget build(BuildContext context) {
    final weeks = photos.map((p) => p.weekStart).toSet().toList()..sort();
    final current = weeks.isNotEmpty ? weeks.last : null;
    final previous = weeks.length > 1 ? weeks[weeks.length - 2] : null;

    Widget photoCell(DateTime? week, String angle) {
      final p = week == null
          ? null
          : photos.where((x) => x.weekStart == week && x.angle == angle).firstOrNull;
      return Expanded(
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: FormaColors.cardRaised, borderRadius: BorderRadius.circular(12)),
            clipBehavior: Clip.antiAlias,
            child: p?.url != null
                ? Image.network(p!.url!, fit: BoxFit.cover)
                : Center(
                    child: Text(photoAnglesAr[angle]!, style: const TextStyle(color: FormaColors.textSecondary))),
          ),
        ),
      );
    }

    final last = inbody.isNotEmpty ? inbody.last : null;
    final prev = inbody.length > 1 ? inbody[inbody.length - 2] : null;

    String delta(double? a, double? b, String unit) {
      if (a == null || b == null) return '';
      final d = a - b;
      return ' (${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)}$unit)';
    }

    return ListView(padding: const EdgeInsets.all(8), children: [
      const Padding(
        padding: EdgeInsets.all(8),
        child: Text('صور التطور: السابق مقابل الحالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      if (photos.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('ما رفع المتدرب صور للحين', style: TextStyle(color: FormaColors.textSecondary)),
        ),
      const Padding(padding: EdgeInsets.fromLTRB(8, 8, 8, 0), child: Text('الأسبوع السابق')),
      Row(children: [for (final a in photoAnglesAr.keys) photoCell(previous, a)]),
      const Padding(padding: EdgeInsets.fromLTRB(8, 8, 8, 0), child: Text('الأسبوع الحالي')),
      Row(children: [for (final a in photoAnglesAr.keys) photoCell(current, a)]),
      const SizedBox(height: 16),
      const Padding(
        padding: EdgeInsets.all(8),
        child: Text('مؤشرات InBody', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      if (last == null)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('ما فيه قراءات InBody', style: TextStyle(color: FormaColors.textSecondary)),
        )
      else ...[
        Row(children: [
          _Metric('الكتلة العضلية',
              '${last.muscleMassKg?.toStringAsFixed(1) ?? '-'} كغ${delta(last.muscleMassKg, prev?.muscleMassKg, '')}',
              (last.muscleMassKg ?? 0) >= (prev?.muscleMassKg ?? 0)),
          _Metric('نسبة الدهون',
              '${last.bodyFatPct?.toStringAsFixed(1) ?? '-'}%${delta(last.bodyFatPct, prev?.bodyFatPct, '')}',
              (last.bodyFatPct ?? 0) <= (prev?.bodyFatPct ?? 100)),
        ]),
        ...inbody.reversed.map((s) => Card(
              child: ListTile(
                title: Text('${s.date.year}/${s.date.month}/${s.date.day}'),
                subtitle: Text(
                  'وزن ${s.weightKg ?? '-'} · عضل ${s.muscleMassKg ?? '-'} · دهون ${s.bodyFatPct ?? '-'}%',
                  style: const TextStyle(color: FormaColors.textSecondary),
                ),
              ),
            )),
      ],
    ]);
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.good);
  final String label;
  final String value;
  final bool good;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: FormaColors.textSecondary)),
              const SizedBox(height: 6),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: good ? FormaColors.emerald : FormaColors.danger)),
            ]),
          ),
        ),
      );
}
