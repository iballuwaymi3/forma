import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:forma_core/forma_core.dart';

import 'shell.dart';

/// الكابتن: مكالمة صوت وفيديو + مساعد صوتي يعرف جاهزيتك وخطة يومك.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, this.api, required this.state});
  final FormaApi? api;
  final TraineeState state;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _Msg {
  const _Msg(this.text, {required this.fromUser});
  final String text;
  final bool fromUser;
}

class _CoachScreenState extends State<CoachScreen> {
  final _tts = FlutterTts();
  final _msgs = <_Msg>[
    const _Msg('هلا! اسألني عن تمارين اليوم، جاهزيتك، أو أكلك.', fromUser: false),
  ];
  final _input = TextEditingController();
  bool _thinking = false;

  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('ar-SA');
    _tts.setSpeechRate(0.5);
  }

  @override
  void dispose() {
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _ask(String q) async {
    if (q.trim().isEmpty) return;
    setState(() {
      _msgs.add(_Msg(q, fromUser: true));
      _thinking = true;
    });
    _input.clear();
    String answer;
    try {
      answer = _live ? await widget.api!.askAssistant(q) : _localAnswer(q);
    } catch (_) {
      answer = _localAnswer(q);
    }
    if (!mounted) return;
    setState(() {
      _msgs.add(_Msg(answer, fromUser: false));
      _thinking = false;
    });
    await _tts.speak(answer);
  }

  /// إجابات محلية من سياق اليوم (لما ما يكون السيرفر وGemini مربوطين)
  String _localAnswer(String q) {
    final s = widget.state;
    final n = normalizeArabic(q);
    bool has(List<String> w) => w.any((x) => n.contains(normalizeArabic(x)));

    if (has(['جاهز', 'جاهزيه', 'تعبان', 'ارهاق'])) {
      final r = s.readiness;
      if (r == null) return 'ما سجلت جاهزيتك اليوم. سوّ الاستبيان الصباحي أو زامن ساعتك من صفحة اليوم.';
      if (r >= 75) return 'جاهزيتك $r٪، ممتازة. تقدر تتمرن بالشدة المعتادة.';
      if (r >= 50) return 'جاهزيتك $r٪، متوسطة. تمرّن بس خفف الشدة شوي وركز على التكنيك.';
      return 'جاهزيتك $r٪، منخفضة. الأفضل يوم خفيف أو راحة، وبلّغ الكابتن.';
    }
    if (has(['تمرين', 'تمارين', 'اليوم', 'جدول', 'برنامج'])) {
      final items = s.todayItems;
      if (items.isEmpty) return 'ما عندك تمارين اليوم، يوم راحة.';
      final list = items.map((i) => '${i.exercise.nameAr} ${i.sets} جولات').join('، ');
      return 'تمارينك: $list.';
    }
    if (has(['بروتين', 'اكل', 'سعرات', 'كارب', 'دهون', 'تغذيه'])) {
      final t = s.targets;
      final l = s.today;
      return 'هدفك اليوم ${t.proteinG} غرام بروتين و${t.calories} سعرة. '
          'سجلت للحين ${l.proteinG} غرام بروتين و${l.calories} سعرة.';
    }
    if (has(['ماء', 'موي', 'مويه'])) {
      final l = s.today;
      return 'شربت ${(l.waterMl / 1000).toStringAsFixed(1)} لتر من أصل ${(s.targets.waterMl / 1000).toStringAsFixed(1)}.';
    }
    if (has(['نوم', 'نمت'])) {
      return s.sleepHours == null
          ? 'زامن ساعتك عشان أعرف نومك. الهدف 7 إلى 9 ساعات.'
          : 'نمت ${s.sleepHours!.toStringAsFixed(1)} ساعة. الهدف 7 إلى 9 ساعات.';
    }
    return 'هذا السؤال بوصله للكابتن. ولما يرتبط التطبيق بالسيرفر بجاوبك بالذكاء الاصطناعي بشكل أدق.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الكابتن')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CallScreen(api: widget.api, traineeId: 'me', peerName: 'الكابتن'))),
                icon: const Icon(Icons.videocam),
                label: const Text('مكالمة فيديو'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CallScreen(api: widget.api, traineeId: 'me', peerName: 'الكابتن'))),
                icon: const Icon(Icons.call),
                label: const Text('مكالمة صوت'),
              ),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _msgs.length + (_thinking ? 1 : 0),
            itemBuilder: (_, i) {
              if (i == _msgs.length) {
                return const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }
              final m = _msgs[i];
              return Align(
                alignment: m.fromUser ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(
                    color: m.fromUser ? FormaColors.emerald.withValues(alpha: 0.2) : FormaColors.card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(m.text),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              VoiceInputButton(onText: _ask, label: 'اسأل بصوتك'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(hintText: 'أو اكتب سؤالك'),
                    onSubmitted: _ask,
                  ),
                ),
                IconButton(onPressed: () => _ask(_input.text), icon: const Icon(Icons.send)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
