import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forma_core/forma_core.dart';

import 'screens/invite_gate.dart';
import 'screens/shell.dart';

/// شغّل مع السيرفر:  flutter run --dart-define=API_URL=https://...
/// بدون API_URL: نسخة تجريبية (أكواد الدعوة DEMO2026 / ARCHIVE1)
const apiUrl = String.fromEnvironment('API_URL');

void main() => runApp(const TraineeApp());

class TraineeApp extends StatefulWidget {
  const TraineeApp({super.key});

  @override
  State<TraineeApp> createState() => _TraineeAppState();
}

class _TraineeAppState extends State<TraineeApp> {
  final FormaApi? _api = apiUrl.isEmpty ? null : FormaApi(baseUrl: apiUrl);

  /// null = مقفول (ما دخل بدعوة أو حساب)
  bool? _archived;

  @override
  Widget build(BuildContext context) {
    final archived = _archived;
    return MaterialApp(
      title: 'FORMA',
      debugShowCheckedModeBanner: false,
      theme: formaTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: archived == null
          ? InviteGate(api: _api, onEnter: ({required bool archived}) => setState(() => _archived = archived))
          : TraineeShell(
              key: ValueKey(archived),
              api: _api,
              archived: archived,
              onLogout: () {
                _api?.logout();
                setState(() => _archived = null);
              },
            ),
    );
  }
}
