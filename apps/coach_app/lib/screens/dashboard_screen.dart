import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'access_screens.dart';
import 'trainee_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.api});

  /// null = وضع تجريبي
  final FormaApi? api;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<CoachDashboardData> _future = _load();

  Future<CoachDashboardData> _load() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) {
      // تجريبي: نشيل المتدربين اللي انتهى اشتراكهم
      final list = DemoData.dashboard.trainees.where((t) => !DemoAccess.ended.contains(t.id)).toList();
      return CoachDashboardData(
          activeTrainees: list.length, estimatedInvoiceSar: monthlyFeeSar(list.length).toDouble(), trainees: list);
    }
    return api.coachDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة المتدربين'),
        actions: [
          IconButton(
            tooltip: 'الأرشيف',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ArchiveScreen(api: widget.api)));
              setState(() => _future = _load());
            },
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilledButton.icon(
              onPressed: () => showInviteSheet(context, widget.api),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('دعوة'),
            ),
          ),
        ],
      ),
      body: FutureBuilder<CoachDashboardData>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return _ErrorView(message: '${snap.error}', onRetry: () => setState(() => _future = _load()));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final alerts = d.trainees.where((t) => t.needsAttention).toList();
          return RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                Row(children: [
                  Expanded(child: _Stat(label: 'متدربين نشطين', value: '${d.activeTrainees}')),
                  Expanded(
                      child: _Stat(
                          label: 'الفاتورة التقديرية',
                          value: '${d.estimatedInvoiceSar.toStringAsFixed(0)} ر.س')),
                ]),
                if (alerts.isNotEmpty) _AlertBanner(count: alerts.length),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('مرتبين حسب الجاهزية (الأقل أولاً)',
                      style: TextStyle(color: FormaColors.textSecondary)),
                ),
                ...d.trainees.map((t) => _TraineeTile(
                      t: t,
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => TraineeDetailScreen(trainee: t, api: widget.api)));
                        setState(() => _future = _load());
                      },
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: FormaColors.textSecondary)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ]),
        ),
      );
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Card(
        color: FormaColors.danger.withValues(alpha: 0.15),
        child: ListTile(
          leading: const Icon(Icons.warning_amber_rounded, color: FormaColors.danger),
          title: Text('$count متدرب يحتاج تدخل (إصابة أو جاهزية حمراء)'),
        ),
      );
}

class _TraineeTile extends StatelessWidget {
  const _TraineeTile({required this.t, required this.onTap});
  final TraineeCard t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          onTap: onTap,
          title: Row(children: [
            Text(t.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (t.hasActiveInjury) ...[
              const SizedBox(width: 8),
              const Icon(Icons.healing, size: 18, color: FormaColors.danger),
            ],
          ]),
          subtitle: Text(
            'الحصص ${t.sessionsUsed}/${t.sessionsTotal} · التغذية ${t.nutritionWeekPct}%',
            style: const TextStyle(color: FormaColors.textSecondary),
          ),
          trailing: ReadinessBadge(score: t.readiness),
        ),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('تعذّر تحميل البيانات'),
          Text(message, style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
          TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
        ]),
      );
}
