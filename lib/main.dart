import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'services/app_state.dart';
import 'services/med_service.dart';
import 'services/notifications.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/lock_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('de');
  Intl.defaultLocale = 'de';
  await Notifications.instance.init();
  final service = await MedService.create();
  final state = AppState(service);
  await state.init();
  runApp(ChangeNotifierProvider.value(value: state, child: const MyMedzApp()));
}

class MyMedzApp extends StatelessWidget {
  const MyMedzApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'MyMedz',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: state.settings.themeMode,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Stack(
        children: [
          child!,
          if (state.locked) const Positioned.fill(child: LockScreen()),
        ],
      ),
      home: state.settings.onboarded ? const HomeShell() : const OnboardingScreen(),
    );
  }
}
