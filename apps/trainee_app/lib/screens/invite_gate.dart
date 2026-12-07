import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

/// بوابة الدعوة: التطبيق مقفول كامل لين يدخل المتدرب كود دعوة من الكابتن أو يسجّل دخول بحسابه.
/// [onEnter] تنادى بعد الدخول وفيها هل الحساب نشط أو في الأرشيف.
class InviteGate extends StatefulWidget {
  const InviteGate({super.key, this.api, required this.onEnter});
  final FormaApi? api;
  final void Function({required bool archived}) onEnter;

  @override
  State<InviteGate> createState() => _InviteGateState();
}

/// أكواد النسخة التجريبية (بدون سيرفر)
const demoActiveCode = 'DEMO2026';
const demoArchiveCode = 'ARCHIVE1';

class _InviteGateState extends State<InviteGate> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _continue() {
    final code = _code.text.trim().toUpperCase();
    if (code.length < 6) {
      setState(() => _error = 'اكتب كود الدعوة كامل');
      return;
    }
    final api = widget.api;
    if (api == null) {
      // النسخة التجريبية
      if (code == demoActiveCode) return widget.onEnter(archived: false);
      if (code == demoArchiveCode) return widget.onEnter(archived: true);
      setState(() => _error = 'الكود غير صحيح');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _JoinForm(api: api, code: code, onDone: () => widget.onEnter(archived: false)),
    ));
  }

  Future<void> _login() async {
    final api = widget.api;
    if (api == null) {
      setState(() => _error = 'تسجيل الدخول يحتاج ربط السيرفر');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (c) => LoginScreen(
        api: api,
        expectedRole: 'trainee',
        onSuccess: () async {
          Navigator.of(c).pop();
          final status = await api.myStatus();
          widget.onEnter(archived: !status.active);
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 48),
          const Icon(Icons.lock_outline, size: 72, color: FormaColors.emerald),
          const SizedBox(height: 16),
          const Text('FORMA',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: FormaColors.emerald)),
          const SizedBox(height: 12),
          const Text('التطبيق يحتاج دعوة من الكابتن حقك',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('اطلب من الكابتن كود الدعوة واكتبه هنا',
              textAlign: TextAlign.center, style: TextStyle(color: FormaColors.textSecondary)),
          const SizedBox(height: 32),
          TextField(
            controller: _code,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 24, letterSpacing: 4, fontWeight: FontWeight.bold),
            decoration: InputDecoration(hintText: 'XXXXXXXX', errorText: _error),
            onSubmitted: (_) => _continue(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _continue,
            child: const Text('دخول بالدعوة'),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: _login, child: const Text('عندي حساب؟ تسجيل دخول')),
          if (widget.api == null) ...[
            const SizedBox(height: 24),
            const Text(
              'نسخة تجريبية: $demoActiveCode للدخول، $demoArchiveCode لمعاينة وضع الأرشيف',
              textAlign: TextAlign.center,
              style: TextStyle(color: FormaColors.textSecondary, fontSize: 12),
            ),
          ],
        ]),
      ),
    );
  }
}

/// بعد الكود: بيانات الحساب
class _JoinForm extends StatefulWidget {
  const _JoinForm({required this.api, required this.code, required this.onDone});
  final FormaApi api;
  final String code;
  final VoidCallback onDone;

  @override
  State<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<_JoinForm> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _pass = TextEditingController();
  String _gender = 'male';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _login.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().length < 2 || _login.text.trim().length < 5 || _pass.text.length < 8) {
      setState(() => _error = 'عبّي كل الحقول، وكلمة المرور 8 أحرف أو أكثر');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.join(
        code: widget.code,
        fullName: _name.text.trim(),
        login: _login.text.trim(),
        password: _pass.text,
        gender: _gender,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onDone();
    } catch (_) {
      setState(() => _error = 'الكود غير صحيح أو منتهي، أو الحساب موجود من قبل');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حسابك')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Text('كود الدعوة: ${widget.code}', style: const TextStyle(color: FormaColors.emerald)),
        const SizedBox(height: 16),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم')),
        const SizedBox(height: 12),
        TextField(
            controller: _login,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'الجوال أو الإيميل')),
        const SizedBox(height: 12),
        TextField(
            controller: _pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'male', label: Text('ذكر')),
            ButtonSegment(value: 'female', label: Text('أنثى')),
          ],
          selected: {_gender},
          onSelectionChanged: (s) => setState(() => _gender = s.first),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!, style: const TextStyle(color: FormaColors.danger)),
          ),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('ابدأ'),
        ),
      ]),
    );
  }
}
