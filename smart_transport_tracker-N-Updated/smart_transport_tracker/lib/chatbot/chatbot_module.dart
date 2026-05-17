import 'package:flutter/widgets.dart';

import 'repositories/chat_repository.dart';
import 'services/supabase_service.dart';

/// One-call bootstrap for the chatbot module.
///
/// - If your host app has already called `Supabase.initialize`, pass nothing
///   and the module will reuse it.
/// - If you want the module to initialise Supabase on its own, pass [url]
///   and [anonKey].
/// - If neither is provided (or [url] points at the demo host), the module
///   runs in fully offline / demo mode.
class ChatbotModule {
  ChatbotModule._();

  static Future<void> init({
    String? supabaseUrl,
    String? supabaseAnonKey,
  }) async {
    WidgetsFlutterBinding.ensureInitialized();
    await ChatRepository.initHive();
    await ChatbotSupabaseService.instance.initIfNeeded(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }
}
