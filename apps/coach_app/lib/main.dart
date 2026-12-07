import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forma_core/forma_core.dart';

import 'screens/dashboard_screen.dart';

/// شغّل مع السيرفر:  flutter run --dart-define=API_URL=http://10.0.2.2:8000
/// بدون API_URL يشتغل بالبيانات التجريبية مباشرة.
const apiUrl = String.fromEnvironment('API_URL');

void main() => runApp(const CoachApp());

class CoachApp extends StatefulWidget {
  const CoachApp({super.key});

  @override
  State<CoachApp> createState() => _CoachAppState();
}

class _CoachAppState extends State<CoachApp> {
  final FormaApi? _api = apiUrl.isEmpty ? null : FormaApi(baseUrl: apiUrl);

  @override
  Widget build(BuildContext context) {
    final api = _api;
    return MaterialApp(
      title: 'FORMA Coach',
      debugShowCheckedModeBanner: false,
      theme: formaTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: api == null || api.isLoggedIn
          ? DashboardScreen(api: api)
          : LoginScreen(api: api, expectedRole: 'coach', onSuccess: () => setState(() {})),
    );
  }
}
