import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

class MuscleScreen extends StatefulWidget {
  const MuscleScreen({super.key, required this.trainee, this.api});
  final TraineeCard trainee;
  final FormaApi? api;

  @override
  State<MuscleScreen> createState() => _MuscleScreenState();
}

class _MuscleScreenState extends State<MuscleScreen> {
  late Future<List<MuscleRow>> _future = _load();

  Future<List<MuscleRow>> _load() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) return DemoData.muscles;
    return api.muscles(widget.trainee.id);
  }

  Color _statusColor(String s) => switch (s) {
        'optimal' => FormaColors.emerald,
        'overload' => FormaColors.danger,
        _ => FormaColors.amber,
      };

  Future<void> _deload() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الوضع التجريبي: اربط السيرفر لتنفيذ التخفيف')));
      return;
    }
    final preview = await api.autoDeload(widget.trainee.id, apply: false);
    if (!mounted) return;
    if (preview.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('ما فيه شي يحتاج تخفيف اليوم')));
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
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم التخفيف وتسجيله في سجل البرنامج')));
      setState(() => _future = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trainee;
    return Scaffold(
      appBar: AppBar(title: Text('تحليل العضلات · ${t.fullName}')),
      floatingActionButton: t.needsAttention
          ? FloatingActionButton.extended(
              backgroundColor: FormaColors.danger,
              onPressed: _deload,
              icon: const Icon(Icons.trending_down),
              label: const Text('تخفيف تلقائي'),
            )
          : null,
      body: FutureBuilder<List<MuscleRow>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: snap.data!.map((m) {
              final c = _statusColor(m.status);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                          child: Text(muscleNamesAr[m.muscle] ?? m.muscle,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Text('${m.effective.toStringAsFixed(1)} جولة',
                          style: TextStyle(color: c, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (m.effective / 20).clamp(0, 1).toDouble(),
                        minHeight: 8,
                        color: c,
                        backgroundColor: FormaColors.cardRaised,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('مباشر ${m.direct.toStringAsFixed(1)} · غير مباشر ${m.indirect.toStringAsFixed(1)}',
                        style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
                    ...m.messagesAr.map((msg) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('• $msg', style: TextStyle(color: c, fontSize: 13)),
                        )),
                  ]),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
