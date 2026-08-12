import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scalewealthestate/config/supabase_config.dart';
import 'package:scalewealthestate/config/routes.dart';
import 'package:scalewealthestate/core/theme/app_theme.dart';
import 'package:scalewealthestate/core/constants/app_strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── System UI ──
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // ── Lock orientation to portrait (mobile only; web/desktop stay free) ──
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  // ── Load environment variables ──
  await dotenv.load(fileName: 'env.txt');

  // ── Initialize Supabase ──
  await SupabaseConfig.initialize();

  // ── Initialize SharedPreferences ──
  final prefs = await SharedPreferences.getInstance();
  final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

  // ── Run app ──
  runApp(
    ProviderScope(
      overrides: [
        onboardingCompletedProvider.overrideWithValue(onboardingCompleted),
      ],
      child: const ScaleWealthApp(),
    ),
  );
}

/// Root application widget
class ScaleWealthApp extends ConsumerWidget {
  const ScaleWealthApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppStrings.appFullName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
