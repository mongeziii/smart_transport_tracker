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

  /// Hive [boxRoutes] keys for last-synced transport payloads (offline UI).
  static const String keyCachedStops = 'cached_stops_v1';
  static const String keyCachedRoutes = 'cached_routes_v1';
  static const String keyCachedAlerts = 'cached_alerts_v1';
  static const String keyCachedVehicles = 'cached_vehicles_v1';

  /// Pending Supabase writes when the device was offline (JSON maps).
  static const String keyOfflineSyncQueue = 'offline_sync_queue_v1';

  // Settings keys
  /// Hive key for [ThemeMode.name] (`system`, `light`, `dark`).
  static const String keyThemeMode = 'themeMode';
  static const String keyLanguage = 'language_code';
  static const String keyOnboardingComplete = 'onboarding_complete';

  /// User accepted Terms, Privacy, location, SOS & demo disclaimers (Hive bool).
  static const String keyLegalAgreementAccepted = 'legal_agreement_accepted_v1';

  /// ISO-8601 UTC when [keyLegalAgreementAccepted] was set.
  static const String keyLegalAgreementAcceptedAt =
      'legal_agreement_accepted_at_iso_v1';

  /// Version string the user last agreed to; see [legalAgreementCurrentVersion].
  static const String keyLegalAgreementVersion = 'legal_agreement_signed_version_v1';

  /// Bump this when legal copy changes materially to require re-acceptance.
  static const String legalAgreementCurrentVersion = '1.0';

  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyVoiceAssistantEnabled = 'voice_assistant_enabled';
  static const String keyShakeSosEnabled = 'shake_sos_enabled';

  /// Last successful pull of remote transport/ticket data (ISO-8601).
  static const String keyLastDataSyncIso = 'last_data_sync_iso_v1';

  /// Demo-only stored ZAR balance for UI (not a real wallet).
  static const String keyDemoWalletBalanceZar = 'demo_wallet_balance_zar_v1';

  /// Favorite route IDs for one-tap commute chips (Hive settings).
  static const String keyCommuteAmFavoriteId = 'commute_am_favorite_id_v1';
  static const String keyCommutePmFavoriteId = 'commute_pm_favorite_id_v1';

  /// When true, prepend training alerts to [fetchAlerts] results.
  static const String keyDemoIncidentDrill = 'demo_incident_drill_v1';

  /// When true, seed sample tickets/favorites when lists are empty (even online).
  static const String keyForceDemoSeed = 'force_demo_seed_v1';

  /// Local-only log when panic mode starts (admin dashboard visibility).
  static const String keyLocalSosLog = 'local_sos_events_v1';

  /// Hive keys for personal emergency contact (SOS).
  static const String keyEmergencyContactName = 'emergency_contact_name';
  static const String keyEmergencyContactPhone = 'emergency_contact_phone';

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
