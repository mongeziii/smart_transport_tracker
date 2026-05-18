/// Application-wide constants.
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Smart Transport';
  static const String appTagline = 'Move smarter. Travel together.';
  static const String appVersion = '1.0.0';

  // Default location: Durban, South Africa
  static const double defaultLatitude = -29.8587;
  static const double defaultLongitude = 31.0218;
  static const double defaultZoom = 14.0;

  // Map
  static const String mapTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String mapAttribution = '© OpenStreetMap contributors';

  // Refresh intervals
  static const Duration locationUpdateInterval = Duration(seconds: 5);
  static const Duration vehicleRefreshInterval = Duration(seconds: 10);
  static const Duration weatherRefreshInterval = Duration(minutes: 15);

  // Caching
  static const Duration cacheValidity = Duration(hours: 6);
  static const int maxCachedRoutes = 50;

  // Hive Boxes
  static const String boxSettings = 'settings_box';
  static const String boxFavorites = 'favorites_box';
  static const String boxTickets = 'tickets_box';
  static const String boxRoutes = 'routes_box';
  static const String boxUser = 'user_box';

  // AACI Hive Boxes
  static const String boxAaciSessions = 'aaci_sessions_box';
  static const String boxAaciCache = 'aaci_cache_box';

  // Settings keys
  static const String keyThemeMode = 'theme_mode';
  static const String keyLanguage = 'language_code';
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyVoiceAssistantEnabled = 'voice_assistant_enabled';

  // AACI Settings Keys
  static const String keyAaciAdaptiveMode = 'aaci_adaptive_mode';

  // AACI Thresholds
  static const int aaciLowBatteryThreshold = 15;
  static const int aaciMinSessionsForPattern = 2;
  static const int aaciMaxStoredSessions = 500;

  // Fare Calculation (ZAR)
  static const double baseFare = 12.00;
  static const double ratePerKm = 2.50;
  static const double peakHourMultiplier = 1.25;
  static const Map<String, double> transportTypeMultiplier = {
    'taxi': 1.00,
    'minibus': 0.85,
    'bus': 1.10,
    'rapid': 1.30,
  };

  // Peak hours
  static const List<int> peakHoursMorning = [6, 7, 8, 9];
  static const List<int> peakHoursEvening = [16, 17, 18, 19];

  // Loyalty
  static const int pointsPerTrip = 10;
  static const int pointsPerRating = 5;
  static const int pointsPerSharing = 15;

  // Validation
  static const int minPasswordLength = 6;
  static const int maxFullNameLength = 50;

  // Currency
  static const String currencySymbol = 'R';
  static const String currencyCode = 'ZAR';
}
