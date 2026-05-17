import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'chatbot/chatbot_module.dart';
import 'core/constants/app_constants.dart';
import 'core/utils/app_logger.dart';
import 'localization/app_strings.dart';
import 'providers/app_providers.dart';
import 'routes/app_router.dart' show goRouterProvider;
import 'services/connectivity_service.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'widgets/shake_sos_host.dart';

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
  await ChatbotModule.init();
  await ConnectivityService.instance.init();
  await NotificationService.instance.init();

  // ProviderScope must wrap any widget that uses Riverpod providers
  // (including [goRouterProvider], auth, settings, data providers).
  runApp(
    const ProviderScope(
      child: SmartTransportApp(),
    ),
  );
}

class SmartTransportApp extends ConsumerWidget {
  const SmartTransportApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    // Single GoRouter instance from [goRouterProvider]; use read so theme /
    // locale rebuilds do not re-subscribe to the router provider. Redirects
    // still refresh via that provider's internal [ValueNotifier].
    final router = ref.read(goRouterProvider);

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
      builder: (context, child) {
        return ShakeSosHost(
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}
