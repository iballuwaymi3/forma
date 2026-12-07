import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forma_core/forma_core.dart';

import 'trainee_detail_screen.dart';

/// حالة الوضع التجريبي (بدون سيرفر)
class DemoAccess {
  DemoAccess._();
  static final Set<String> ended = {};
  static final List<ArchivedTrainee> archived = [
    ArchivedTrainee(id: 'a1', fullName: 'خالد', endedOn: DateTime(2026, 11, 20), sessionsUsed: 12, sessionsTotal: 12),
  ];
}

const _durations = <(String, int?)>[
  ('شهر', 30),
  ('3 أشهر', 90),
  ('6 أشهر', 180),
  ('مفتوح', null),
];

/// إنشاء كود دعوة ومشاركته
Future<void> showInviteSheet(BuildContext context, FormaApi? api) async {
  int? days = 30;
  Invite? invite;
  String? error;
  bool busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: FormaColors.card,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) {
        Future<void> create() async {
          setSt(() {
            busy = true;
            error = null;
          });
          try {
            if (api == null || !api.isLoggedIn) {
              const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
              final r = Random.secure();
              final code = List.generate(8, (_) => alphabet[r.nextInt(alphabet.length)]).join();
              invite = Invite(code, DateTime.now().add(const Duration(days: 7)), days);
            } else {
              invite = await api.createInvite(accessDays: days);
            }
          } catch (_) {
            error = 'تعذّر إنشاء الدعوة';
          }
          setSt(() => busy = false);
        }

        final inv = invite;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('دعوة متدرب جديد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('المتدرب ما يقدر يفتح التطبيق إلا بكود دعوة منك',
                style: TextStyle(color: FormaColors.textSecondary)),
            const SizedBox(height: 16),
            if (inv == null) ...[
              const Text('مدة الاشتراك'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _durations
                    .map((d) => ChoiceChip(
                          label: Text(d.$1),
                          selected: days == d.$2,
                          onSelected: (_) => setSt(() => days = d.$2),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              const Text('لما تنتهي المدة، المتدرب يتحوّل للأرشيف: يشوف تاريخه بس وما يقدر يسجّل جديد.',
                  style: TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
              if (error != null) Text(error!, style: const TextStyle(color: FormaColors.danger)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : create,
                child: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('إنشاء كود الدعوة'),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: FormaColors.cardRaised,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: FormaColors.emerald),
                ),
                child: SelectableText(inv.code,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 32, letterSpacing: 6, fontWeight: FontWeight.w900, color: FormaColors.emerald)),
              ),
              const SizedBox(height: 8),
              Text(
                'صالح لين ${formatDateAr(inv.expiresAt)} · يستخدم مرة وحدة · '
                'الاشتراك: ${inv.accessDays == null ? 'مفتوح' : '${inv.accessDays} يوم'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: inv.shareTextAr));
                  if (c.mounted) {
                    ScaffoldMessenger.of(c).showSnackBar(
                        const SnackBar(content: Text('انسخت الدعوة، الصقها للمتدرب في الواتساب')));
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('نسخ الدعوة'),
              ),
            ],
          ]),
        );
      },
    ),
  );
}

/// الأرشيف: المتدربين اللي انتهى اشتراكهم
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key, this.api});
  final FormaApi? api;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  late Future<List<ArchivedTrainee>> _future = _load();

  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  Future<List<ArchivedTrainee>> _load() async {
    if (_live) return widget.api!.archivedTrainees();
    final ended = DemoData.dashboard.trainees
        .where((t) => DemoAccess.ended.contains(t.id))
        .map((t) => ArchivedTrainee(
            id: t.id, fullName: t.fullName, endedOn: DateTime.now(),
            sessionsUsed: t.sessionsUsed, sessionsTotal: t.sessionsTotal));
    return [...ended, ...DemoAccess.archived];
  }

  Future<void> _reactivate(ArchivedTrainee a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('إعادة تفعيل ${a.fullName}؟'),
        content: const Text('يرجع يقدر يسجّل ويتواصل معك، ويدخل في فاتورتك الشهرية.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تفعيل')),
        ],
      ),
    );
    if (ok != true) return;
    if (_live) {
      await widget.api!.reactivateTrainee(a.id);
    } else {
      DemoAccess.ended.remove(a.id);
      DemoAccess.archived.removeWhere((x) => x.id == a.id);
    }
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأرشيف')),
      body: FutureBuilder<List<ArchivedTrainee>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('خطأ: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(child: Text('ما فيه متدربين في الأرشيف', style: TextStyle(color: FormaColors.textSecondary)));
          }
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: list
                .map((a) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.inventory_2_outlined, color: FormaColors.amber),
                        title: Text(a.fullName),
                        subtitle: Text(
                          'انتهى ${a.endedOn == null ? '' : formatDateAr(a.endedOn!)} · الحصص ${a.sessionsUsed}/${a.sessionsTotal}',
                          style: const TextStyle(color: FormaColors.textSecondary),
                        ),
                        trailing: TextButton(onPressed: () => _reactivate(a), child: const Text('تفعيل')),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => TraineeDetailScreen(
                            api: widget.api,
                            archived: true,
                            trainee: TraineeCard(
                              id: a.id, fullName: a.fullName, readiness: null,
                              sessionsUsed: a.sessionsUsed, sessionsTotal: a.sessionsTotal,
                              nutritionWeekPct: 0, hasActiveInjury: false),
                          ),
                        )),
                      ),
                    ))
                .toList(),
          );
        },
      ),
    );
  }
}
