import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'coach_button.dart';
import 'shell.dart';

/// حسابي: بيانات المتدرب + الاشتراك + أهداف التغذية + الشروط والأحكام + تسجيل الخروج
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.api, required this.state, this.onLogout});
  final FormaApi? api;
  final TraineeState state;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final st = state.status ?? demoStatus(archived: state.archived);
        final t = state.targets;
        final left = st.daysLeft(DateTime.now());
        return Scaffold(
          appBar: AppBar(title: const Text('حسابي'), actions: coachActions(context, api: api, state: state)),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            // ─── الرأس ───
            Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: FormaColors.emerald.withValues(alpha: 0.2),
                child: Text(
                  _initial(st.fullName),
                  style: const TextStyle(fontSize: 26, color: FormaColors.emerald, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(st.fullName ?? 'المتدرب',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('مدربك: ${st.coachName ?? '-'}', style: const TextStyle(color: FormaColors.textSecondary)),
                ]),
              ),
            ]),
            const SizedBox(height: 16),

            // ─── الاشتراك ───
            _Card(
              title: 'الاشتراك',
              icon: Icons.workspace_premium_outlined,
              children: [
                _Row('الحالة', st.active ? 'نشط' : 'منتهي (أرشيف)',
                    color: st.active ? FormaColors.emerald : FormaColors.amber),
                _Row('ينتهي في', st.accessEndsOn == null ? 'مفتوح' : formatDateAr(st.accessEndsOn!)),
                if (left != null && left >= 0) _Row('المتبقي', '$left يوم'),
                if (st.sessionsTotal > 0) ...[
                  _Row('الجلسات', '${st.sessionsUsed} من ${st.sessionsTotal}'),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                      value: (st.sessionsUsed / st.sessionsTotal).clamp(0, 1).toDouble(),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(4),
                      color: FormaColors.emerald,
                      backgroundColor: FormaColors.cardRaised,
                    ),
                  ),
                ],
              ],
            ),

            // ─── البيانات الشخصية ───
            _Card(
              title: 'بياناتي',
              icon: Icons.person_outline,
              children: [
                if (st.phone != null) _Row('الجوال', st.phone!),
                if (st.email != null) _Row('الإيميل', st.email!),
                _Row('الجنس', st.gender == 'female' ? 'أنثى' : 'ذكر'),
                if (st.birthDate != null) _Row('تاريخ الميلاد', formatDateAr(st.birthDate!)),
                if (st.goals != null && st.goals!.isNotEmpty) _Row('الهدف', st.goals!),
                if (st.joinedAt != null) _Row('تاريخ الانضمام', formatDateAr(st.joinedAt!)),
              ],
            ),

            // ─── أهدافي اليومية ───
            _Card(
              title: 'أهدافي اليومية (يحددها مدربك)',
              icon: Icons.restaurant_outlined,
              children: [
                _Row('السعرات', '${t.calories} سعرة'),
                _Row('البروتين', '${t.proteinG} جم'),
                _Row('الكربوهيدرات', '${t.carbsG} جم'),
                _Row('الدهون', '${t.fatG} جم'),
                _Row('الماء', '${(t.waterMl / 1000).toStringAsFixed(1)} لتر'),
              ],
            ),

            // ─── الشروط والخصوصية ───
            Card(
              color: FormaColors.card,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.gavel_outlined, color: FormaColors.emerald),
                  title: const Text('الشروط والأحكام وسياسة الخصوصية'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const TermsScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: FormaColors.textSecondary),
                  title: const Text('طلب حذف حسابي وبياناتي'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('حذف الحساب'),
                      content: const Text(
                          'حسب نظام حماية البيانات الشخصية يحق لك حذف حسابك وكل بياناتك نهائياً. تواصل مع مدربك أو مع دعم FORMA وبيتم الحذف خلال 30 يوم.'),
                      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),

            if (onLogout != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: FormaColors.danger,
                  side: const BorderSide(color: FormaColors.danger),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('تسجيل الخروج'),
                      content: const Text('متأكد تبي تطلع من حسابك؟'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('خروج')),
                      ],
                    ),
                  );
                  if (ok == true) onLogout!();
                },
                icon: const Icon(Icons.logout),
                label: const Text('تسجيل الخروج'),
              ),
            const SizedBox(height: 12),
            const Center(
              child: Text('FORMA · $termsVersionAr',
                  style: TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
            ),
          ]),
        );
      },
    );
  }

  static String _initial(String? name) {
    final n = (name ?? '').trim();
    return n.isEmpty ? '؟' : n.characters.first;
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: FormaColors.card,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: FormaColors.emerald, size: 20),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const SizedBox(height: 10),
          ...children,
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: Text(label, style: const TextStyle(color: FormaColors.textSecondary))),
        Expanded(child: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// صفحة الشروط والأحكام
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشروط والأحكام')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text(termsVersionAr, style: TextStyle(color: FormaColors.textSecondary)),
        const SizedBox(height: 12),
        for (final s in termsAr) ...[
          Text(s.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: FormaColors.emerald)),
          const SizedBox(height: 6),
          Text(s.body, style: const TextStyle(height: 1.7)),
          const SizedBox(height: 16),
        ],
      ]),
    );
  }
}
