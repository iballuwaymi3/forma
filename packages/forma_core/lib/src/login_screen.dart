import 'package:flutter/material.dart';

import 'api_client.dart';
import 'theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api, required this.expectedRole, required this.onSuccess});
  final FormaApi api;
  final String expectedRole; // 'coach' or 'trainee'
  final VoidCallback onSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _login = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final role = await widget.api.login(_login.text.trim(), _pass.text);
      if (role != widget.expectedRole) {
        setState(() => _error = 'هذا الحساب ليس لهذا التطبيق');
      } else {
        widget.onSuccess();
      }
    } catch (_) {
      setState(() => _error = 'بيانات الدخول غير صحيحة أو السيرفر غير متاح');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 60),
          const Text('FORMA',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: FormaColors.emerald)),
          const SizedBox(height: 40),
          TextField(controller: _login, decoration: const InputDecoration(labelText: 'الجوال أو الإيميل')),
          const SizedBox(height: 12),
          TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'كلمة المرور')),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: FormaColors.danger)),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('دخول'),
          ),
        ]),
      ),
    );
  }
}
