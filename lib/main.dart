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
import 'package:scalewealthestate/utils/web_reload_helper.dart';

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

  // ── Surface build errors on screen instead of a silent blank screen ──
  // (Release web silently swallows exceptions; this turns "blank" into a
  // readable diagnostics screen and logs to the browser console.)
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return _AppErrorView(details: details);
  };
  FlutterError.onError = (FlutterErrorDetails details) {
    // print() reaches the browser console even in release builds.
    print('SCALEWEALTH ERROR: ${details.exceptionAsString()}');
    if (details.stack != null) {
      print('SCALEWEALTH STACK: ${details.stack}');
    }
  };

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

/// Error widget shown in place of a crashed frame (replaces Flutter's
/// default silent blank/grey error box, especially on release web).
class _AppErrorView extends StatelessWidget {
  final FlutterErrorDetails details;
  const _AppErrorView({required this.details});

  @override
  Widget build(BuildContext context) {
    final message = details.exceptionAsString();
    return Material(
      color: const Color(0xFF1A1A2E),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 48),
              const SizedBox(height: 16),
              const Text(
                'Something went wrong rendering this screen.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFCA5A5),
                  fontSize: 12,
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () {
                  reloadWebApp();
                },
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reload the page to try again'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
