import 'package:flutter/material.dart';

/// Lightweight runtime translations for the labels users actually
/// see. Wired up via the `settingsProvider.languageCode`.
///
/// For a more complete implementation, switch to `flutter gen-l10n`
/// with .arb files — the keys here mirror what those would emit.
class AppStrings {
  AppStrings._();

  static const Map<String, Map<String, String>> _strings = {
    'en': {
      'app_name': 'Smart Transport',
      'home_greeting_morning': 'Good morning',
      'home_greeting_afternoon': 'Good afternoon',
      'home_greeting_evening': 'Good evening',
      'plan_trip': 'Plan a trip',
      'live_tracking': 'Live tracking',
      'tickets': 'Tickets',
      'profile': 'Profile',
      'sign_in': 'Sign in',
      'sign_up': 'Sign up',
      'sign_out': 'Sign out',
      'settings': 'Settings',
      'alerts': 'Alerts',
      'voice_assistant': 'Voice assistant',
      'favorites': 'Favourites',
      'no_alerts': 'No active alerts',
      'find_routes': 'Find routes',
      'buy_ticket': 'Buy ticket',
      'appearance': 'Appearance',
      'light_mode': 'Light mode',
      'dark_mode': 'Dark mode',
      'auto': 'Auto',
    },
    'zu': {
      'app_name': 'I-Smart Transport',
      'home_greeting_morning': 'Sawubona ekuseni',
      'home_greeting_afternoon': 'Sawubona ntambama',
      'home_greeting_evening': 'Sawubona kusihlwa',
      'plan_trip': 'Hlela uhambo',
      'live_tracking': 'Ukulandelela bukhoma',
      'tickets': 'Amathikithi',
      'profile': 'Iphrofayela',
      'sign_in': 'Ngena',
      'sign_up': 'Bhalisa',
      'sign_out': 'Phuma',
      'settings': 'Izilungiselelo',
      'alerts': 'Izexwayiso',
      'voice_assistant': 'Umsizi wezwi',
      'favorites': 'Izintandokazi',
      'no_alerts': 'Azikho izexwayiso',
      'find_routes': 'Thola imizila',
      'buy_ticket': 'Thenga ithikithi',
      'appearance': 'Isimo',
      'light_mode': 'Imodi ekhanyayo',
      'dark_mode': 'Imodi emnyama',
      'auto': 'Ngokwezintelo',
    },
  };

  static String t(BuildContext context, String key, {String code = 'en'}) {
    final pack = _strings[code] ?? _strings['en']!;
    return pack[key] ?? _strings['en']?[key] ?? key;
  }

  static List<Locale> supportedLocales() => const [
        Locale('en'),
        Locale('zu'),
      ];
}
