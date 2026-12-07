import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forma_core/forma_core.dart';
import 'package:health/health.dart';

import 'coach_screen.dart';
import 'shell.dart';

/// اليوم: الجاهزية (ساعة ذكية أو استبيان) + تسجيل التغذية بالأرقام + الماء بالسحب
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.api, required this.state});
  final FormaApi? api;
  final TraineeState state;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _calories = TextEditingController();
  bool _syncing = false;
  bool _saving = false;

  TraineeState get s => widget.state;
  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  @override
  void dispose() {
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    _calories.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  // ───── الساعة الذكية (Apple Health) ─────
  Future<void> _syncWatch() async {
    setState(() => _syncing = true);
    try {
      final health = Health();
      await health.configure();
      const types = [HealthDataType.HEART_RATE_VARIABILITY_SDNN, HealthDataType.SLEEP_ASLEEP];
      final granted = await health.requestAuthorization(types);
      if (!granted) {
        _snack('ما تم السماح بالوصول لبيانات الصحة');
        return;
      }
      final now = DateTime.now();
      final points = await health.getHealthDataFromTypes(
        types: types,
        startTime: now.subtract(const Duration(hours: 24)),
        endTime: now,
      );
      double sleepMin = 0;
      final hrvs = <double>[];
      for (final p in points) {
        final v = p.value;
        if (v is! NumericHealthValue) continue;
        final n = v.numericValue.toDouble();
        if (p.type == HealthDataType.SLEEP_ASLEEP) sleepMin += n;
        if (p.type == HealthDataType.HEART_RATE_VARIABILITY_SDNN) hrvs.add(n);
      }
      if (sleepMin == 0 && hrvs.isEmpty) {
        _snack('ما فيه بيانات نوم أو HRV آخر 24 ساعة. استخدم الاستبيان');
        return;
      }
      final sleepH = sleepMin / 60;
      final hrv = hrvs.isEmpty ? null : hrvs.reduce((a, b) => a + b) / hrvs.length;
      // تقدير مبدئي: النوم (8 ساعات = 50) + HRV (60ms فأكثر = 50)
      final sleepScore = (sleepH / 8).clamp(0, 1) * 50;
      final hrvScore = hrv == null ? sleepScore : (hrv / 60).clamp(0, 1) * 50;
      final score = (sleepScore + hrvScore).round();
      s
        ..readiness = score
        ..sleepHours = sleepH
        ..hrvMs = hrv
        ..update();
      if (_live) {
        await widget.api!.logReadiness(
            date: now, score: score, source: 'watch', sleepHours: sleepH, hrvMs: hrv);
      }
      setState(() {});
    } catch (e) {
      _snack('تعذّرت المزامنة: $e');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _openQuestionnaire() async {
    final score = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FormaColors.card,
      builder: (_) => const _MorningQuestionnaire(),
    );
    if (score == null) return;
    s
      ..readiness = score
      ..update();
    setState(() {});
    if (_live) await widget.api!.logReadiness(date: DateTime.now(), score: score, source: 'questionnaire');
  }

  // ───── التغذية ─────
  void _macroChanged() {
    final log = s.today
      ..proteinG = int.tryParse(_protein.text) ?? 0
      ..carbsG = int.tryParse(_carbs.text) ?? 0
      ..fatG = int.tryParse(_fat.text) ?? 0;
    if (!log.caloriesOverridden) _calories.text = log.macroCalories == 0 ? '' : '${log.macroCalories}';
    setState(() {});
  }

  void _caloriesEdited(String v) {
    final n = int.tryParse(v);
    s.today.caloriesOverride = (n == null || n == s.today.macroCalories) ? null : n;
    setState(() {});
  }

  Future<void> _saveNutrition() async {
    setState(() => _saving = true);
    try {
      if (_live) await widget.api!.logNutrition(DateTime.now(), s.today);
      _snack(_live ? 'تم حفظ تغذية اليوم' : 'تم الحفظ (تجريبي، بدون سيرفر)');
    } catch (_) {
      _snack('تعذّر الحفظ');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = s.targets;
    final log = s.today;
    final adherent = isAdherentDay(log, t);
    return Scaffold(
      appBar: AppBar(
        title: const Text('يومك'),
        actions: [
          if (!s.archived)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: FormaColors.emerald.withValues(alpha: 0.18),
                foregroundColor: FormaColors.emerald,
              ),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => CoachScreen(api: widget.api, state: widget.state))),
              icon: const Icon(Icons.support_agent),
              label: const Text('الكابتن'),
            ),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 16), children: [
        Center(child: ReadinessRing(score: s.readiness)),
        if (s.sleepHours != null || s.hrvMs != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'النوم ${s.sleepHours?.toStringAsFixed(1) ?? '-'} ساعة · HRV ${s.hrvMs?.toStringAsFixed(0) ?? '-'} ms',
              textAlign: TextAlign.center,
              style: const TextStyle(color: FormaColors.textSecondary),
            ),
          ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          OutlinedButton.icon(
            onPressed: (_syncing || s.archived) ? null : _syncWatch,
            icon: _syncing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.watch),
            label: const Text('مزامنة الساعة'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: s.archived ? null : _openQuestionnaire,
            icon: const Icon(Icons.wb_sunny_outlined),
            label: const Text('الاستبيان الصباحي'),
          ),
        ]),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('تغذية اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        AbsorbPointer(
          absorbing: s.archived,
          child: Opacity(
          opacity: s.archived ? 0.45 : 1,
          child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _MacroField(controller: _protein, label: 'البروتين', target: t.proteinG, onChanged: (_) => _macroChanged()),
              _MacroField(controller: _carbs, label: 'الكربوهيدرات', target: t.carbsG, onChanged: (_) => _macroChanged()),
              _MacroField(controller: _fat, label: 'الدهون', target: t.fatG, onChanged: (_) => _macroChanged()),
              const SizedBox(height: 8),
              TextField(
                controller: _calories,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: _caloriesEdited,
                decoration: InputDecoration(
                  labelText: 'مجموع السعرات',
                  suffixText: 'سعرة / ${t.calories}',
                  helperText: log.caloriesOverridden
                      ? 'معدّلة يدوياً (المحسوبة من الماكروز: ${log.macroCalories})'
                      : 'تنحسب تلقائياً: بروتين وكارب ×4، دهون ×9',
                ),
              ),
              const SizedBox(height: 20),
              _WaterSlider(
                valueMl: log.waterMl,
                targetMl: t.waterMl,
                onChanged: (v) => setState(() => log.waterMl = v),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Icon(adherent ? Icons.check_circle : Icons.info_outline,
                    color: adherent ? FormaColors.emerald : FormaColors.amber),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    adherent ? 'ملتزم بأهداف اليوم 👏' : 'الهدف: بروتين ${t.proteinG}غ والسعرات قريبة من ${t.calories}',
                    style: const TextStyle(color: FormaColors.textSecondary),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _saveNutrition,
                child: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('احفظ'),
              ),
            ]),
          ),
        ),
        ),
        ),
      ]),
    );
  }
}

class _MacroField extends StatelessWidget {
  const _MacroField({required this.controller, required this.label, required this.target, required this.onChanged});
  final TextEditingController controller;
  final String label;
  final int target;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(controller.text) ?? 0;
    final pct = target == 0 ? 0.0 : (v / target).clamp(0, 1).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onChanged,
          decoration: InputDecoration(labelText: label, suffixText: 'غ / $target'),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: pct,
          minHeight: 4,
          color: pct >= 0.9 ? FormaColors.emerald : FormaColors.amber,
          backgroundColor: FormaColors.cardRaised,
        ),
      ]),
    );
  }
}

/// الماء بالسحب: كل ما سحبت أكثر زادت الكمية (كل خطوة = كوب 250 مل)
class _WaterSlider extends StatelessWidget {
  const _WaterSlider({required this.valueMl, required this.targetMl, required this.onChanged});
  final int valueMl;
  final int targetMl;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cups = valueMl ~/ waterCupMl;
    final reached = valueMl >= targetMl;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Icon(Icons.water_drop, color: Color(0xFF38BDF8)),
        const SizedBox(width: 6),
        const Text('شرب الماء', style: TextStyle(fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('$cups أكواب · ${(valueMl / 1000).toStringAsFixed(2)} لتر',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: reached ? FormaColors.emerald : FormaColors.textPrimary)),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: const Color(0xFF38BDF8),
          thumbColor: const Color(0xFF38BDF8),
          trackHeight: 10,
        ),
        child: Slider(
          value: valueMl.toDouble().clamp(0, waterMaxMl.toDouble()),
          min: 0,
          max: waterMaxMl.toDouble(),
          divisions: waterMaxMl ~/ waterCupMl,
          label: '$cups أكواب',
          onChanged: (v) {
            final ml = v.round();
            if (ml ~/ waterCupMl != cups) HapticFeedback.selectionClick();
            onChanged(ml);
          },
        ),
      ),
      Text('الهدف ${(targetMl / 1000).toStringAsFixed(1)} لتر (${targetMl ~/ waterCupMl} أكواب)',
          style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
    ]);
  }
}

/// استبيان صباحي لمن ما عنده ساعة ذكية: 4 أسئلة من 1 إلى 5 → نسبة من 100
class _MorningQuestionnaire extends StatefulWidget {
  const _MorningQuestionnaire();

  @override
  State<_MorningQuestionnaire> createState() => _MorningQuestionnaireState();
}

class _MorningQuestionnaireState extends State<_MorningQuestionnaire> {
  static const _questions = ['جودة نومك', 'مستوى طاقتك', 'خفة العضلات (قلة الألم)', 'مزاجك وتركيزك'];
  final _answers = List<int>.filled(_questions.length, 3);

  int get _score =>
      ((_answers.reduce((a, b) => a + b) - _questions.length) * 100 / (_questions.length * 4)).round();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('كيف حالك اليوم؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        for (var i = 0; i < _questions.length; i++)
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_questions[i]),
            Slider(
              value: _answers[i].toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '${_answers[i]}',
              onChanged: (v) => setState(() => _answers[i] = v.round()),
            ),
          ]),
        FilledButton(onPressed: () => Navigator.pop(context, _score), child: Text('احفظ ($_score%)')),
      ]),
    );
  }
}
