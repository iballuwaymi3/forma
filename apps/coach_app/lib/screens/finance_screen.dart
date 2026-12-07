import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

/// المالية: الفاتورة الشهرية + حاسبة عمولة المدرب المؤسس
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.api});
  final FormaApi? api;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  double _trainees = 12;
  double _coaches = 8;
  double _avgCoachFee = 300;

  @override
  Widget build(BuildContext context) {
    final n = _trainees.round();
    final fee = monthlyFeeSar(n);
    final vat = fee * 0.15;
    final coaches = _coaches.round();
    final rate = commissionRatePct(coaches);
    final base = coaches * _avgCoachFee;
    final commission = base * rate / 100;

    return Scaffold(
      appBar: AppBar(title: const Text('المالية')),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
        const _Section('فاتورتك الشهرية'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('المتدربين النشطين: $n'),
              Slider(value: _trainees, min: 0, max: 60, divisions: 60, onChanged: (v) => setState(() => _trainees = v)),
              _Row('الباقة الأساسية (حتى 10 متدربين)', '250 ر.س'),
              _Row('متدربين إضافيين (${n > 10 ? n - 10 : 0} × 20)', '${n > 10 ? (n - 10) * 20 : 0} ر.س'),
              _Row('ضريبة القيمة المضافة 15%', '${vat.toStringAsFixed(2)} ر.س'),
              const Divider(),
              _Row('الإجمالي', '${(fee + vat).toStringAsFixed(2)} ر.س', bold: true),
            ]),
          ),
        ),
        const _Section('عمولة المدرب المؤسس'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('المدربين المؤهلين المحالين: $coaches'),
              Slider(value: _coaches, min: 0, max: 40, divisions: 40, onChanged: (v) => setState(() => _coaches = v)),
              Text('متوسط اشتراك المدرب المحال: ${_avgCoachFee.round()} ر.س'),
              Slider(
                  value: _avgCoachFee,
                  min: 250,
                  max: 800,
                  divisions: 22,
                  onChanged: (v) => setState(() => _avgCoachFee = v)),
              _Ladder(current: coaches),
              const Divider(),
              _Row('نسبتك الحالية', '$rate%', bold: true),
              _Row('عمولتك الشهرية التقديرية', '${commission.toStringAsFixed(0)} ر.س', bold: true),
              const SizedBox(height: 8),
              const Text(
                'المدرب المحال يُحسب مؤهل بعد ما يسدد دورتين فواتير. إذا وصلت 25 مؤهل خلال 90 يوم، تصير 25% دائمة.',
                style: TextStyle(color: FormaColors.textSecondary, fontSize: 12),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Ladder extends StatelessWidget {
  const _Ladder({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    Widget step(String label, String pct, bool active) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? FormaColors.emerald.withValues(alpha: 0.2) : FormaColors.cardRaised,
              border: Border.all(color: active ? FormaColors.emerald : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              Text(pct, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text(label, style: const TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
            ]),
          ),
        );
    return Row(children: [
      step('1–11', '15%', current >= 1 && current <= 11),
      step('12–24', '20%', current >= 12 && current <= 24),
      step('25+', '25%', current >= 25),
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Expanded(child: Text(label, style: style)), Text(value, style: style)]),
    );
  }
}
