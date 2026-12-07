import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

/// شاشة اليوم: الجاهزية + الاستبيان الصباحي + الالتزام الغذائي بضغطة زر.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.api});
  final FormaApi? api;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  int? _readiness;
  bool _protein = false, _calories = false, _water = false;

  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  Future<void> _saveNutrition() async {
    if (!_live) return;
    try {
      await widget.api!.logNutrition(
          date: DateTime.now(), protein: _protein, calories: _calories, water: _water);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر الحفظ')));
      }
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
    setState(() => _readiness = score);
    if (_live) {
      await widget.api!.logReadiness(date: DateTime.now(), score: score, source: 'questionnaire');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('يومك')),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 16), children: [
        Center(child: ReadinessRing(score: _readiness)),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            onPressed: _openQuestionnaire,
            icon: const Icon(Icons.wb_sunny_outlined),
            label: Text(_readiness == null ? 'الاستبيان الصباحي' : 'إعادة التقييم'),
          ),
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('الالتزام الغذائي اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        Card(
          child: Column(children: [
            SwitchListTile(
              title: const Text('حققت هدف البروتين'),
              value: _protein,
              onChanged: (v) {
                setState(() => _protein = v);
                _saveNutrition();
              },
            ),
            SwitchListTile(
              title: const Text('التزمت بالسعرات'),
              value: _calories,
              onChanged: (v) {
                setState(() => _calories = v);
                _saveNutrition();
              },
            ),
            SwitchListTile(
              title: const Text('شربت الماء الكافي'),
              value: _water,
              onChanged: (v) {
                setState(() => _water = v);
                _saveNutrition();
              },
            ),
          ]),
        ),
      ]),
    );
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

  int get _score => ((_answers.reduce((a, b) => a + b) - _questions.length) * 100 /
          (_questions.length * 4))
      .round();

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
        FilledButton(
          onPressed: () => Navigator.pop(context, _score),
          child: Text('احفظ ($_score%)'),
        ),
      ]),
    );
  }
}
