import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forma_core/forma_core.dart';

import 'screens/today_screen.dart';

/// شغّل مع السيرفر:  flutter run --dart-define=API_URL=http://10.0.2.2:8000
const apiUrl = String.fromEnvironment('API_URL');

void main() => runApp(const TraineeApp());

class TraineeApp extends StatefulWidget {
  const TraineeApp({super.key});

  @override
  State<TraineeApp> createState() => _TraineeAppState();
}

class _TraineeAppState extends State<TraineeApp> {
  final FormaApi? _api = apiUrl.isEmpty ? null : FormaApi(baseUrl: apiUrl);

  @override
  Widget build(BuildContext context) {
    final api = _api;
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
      home: api == null || api.isLoggedIn
          ? TodayScreen(api: api)
          : LoginScreen(api: api, expectedRole: 'trainee', onSuccess: () => setState(() {})),
    );
  }
}
