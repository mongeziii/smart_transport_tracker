/// Public API of the AI Transport Assistant module.
///
/// Host apps only need to import this one file to use the module:
///
/// ```dart
/// import 'package:your_app/chatbot/chatbot.dart';
///
/// Navigator.push(
///   context,
///   MaterialPageRoute(builder: (_) => const ChatbotScreen()),
/// );
/// ```
library;

// Models
export 'models/assistant_response.dart';
export 'models/chat_message.dart';
export 'models/transport_context.dart';

// Services
export 'services/ai_engine_service.dart';
export 'services/demo_data_service.dart';
export 'services/supabase_service.dart';
export 'services/voice_service.dart';

// Repositories
export 'repositories/chat_repository.dart';

// Providers
export 'providers/chat_provider.dart';
export 'providers/voice_provider.dart';

// Screens
export 'screens/chatbot_screen.dart';

// Widgets
export 'widgets/chat_composer.dart';
export 'widgets/chat_message_widget.dart';
export 'widgets/suggestion_chips_bar.dart';
export 'widgets/typing_indicator_widget.dart';
export 'widgets/voice_button_widget.dart';

// Utils / theme
export 'utils/chatbot_theme.dart';
export 'utils/formatters.dart';
