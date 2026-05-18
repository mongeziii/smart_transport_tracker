import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/utils/app_logger.dart';
import 'features/aaci/services/adaptive_behavior_service.dart';
import 'localization/app_strings.dart';
import 'providers/app_providers.dart';
import 'routes/app_router.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait — gives the most polished mobile experience.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    AppLogger.w('No .env found; using built-in defaults.');
  }

  await LocalStorageService.instance.init();
  await SupabaseService.instance.init();
  await NotificationService.instance.init();
  AdaptiveBehaviorService.instance.restoreMode(); // synchronous

  runApp(const ProviderScope(child: SmartTransportApp()));
}

class SmartTransportApp extends ConsumerWidget {
  const SmartTransportApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = AppRouter.build(ref);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      locale: Locale(settings.languageCode),
      supportedLocales: AppStrings.supportedLocales(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
