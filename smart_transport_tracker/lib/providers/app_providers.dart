import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../routes/app_router.dart';
import '../services/local_storage_service.dart';

// ---- Settings -------------------------------------------------------------

class SettingsState {
  const SettingsState({
    required this.themeMode,
    required this.languageCode,
    required this.notificationsEnabled,
    required this.voiceAssistantEnabled,
    required this.onboardingComplete,
    required this.legalAgreementAccepted,
    required this.legalAgreementAcceptedAt,
    required this.legalAgreementVersion,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.shakeSosEnabled,
    required this.forceDemoSeed,
  });

  final ThemeMode themeMode;
  final String languageCode;
  final bool notificationsEnabled;
  final bool voiceAssistantEnabled;
  final bool onboardingComplete;
  /// User tapped accept on the legal gate for [legalAgreementVersion].
  final bool legalAgreementAccepted;
  final DateTime? legalAgreementAcceptedAt;
  /// Last version the user agreed to; compared with [AppConstants.legalAgreementCurrentVersion].
  final String legalAgreementVersion;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final bool shakeSosEnabled;

  /// Sample tickets/favorites when empty, even if Supabase is online.
  final bool forceDemoSeed;

  /// `true` when acceptance exists and matches the app’s current legal bundle version.
  bool get isLegalAgreementCurrent =>
      legalAgreementAccepted &&
      legalAgreementVersion == AppConstants.legalAgreementCurrentVersion;

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? notificationsEnabled,
    bool? voiceAssistantEnabled,
    bool? onboardingComplete,
    bool? legalAgreementAccepted,
    DateTime? legalAgreementAcceptedAt,
    String? legalAgreementVersion,
    String? emergencyContactName,
    String? emergencyContactPhone,
    bool? shakeSosEnabled,
    bool? forceDemoSeed,
  }) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        languageCode: languageCode ?? this.languageCode,
        notificationsEnabled:
            notificationsEnabled ?? this.notificationsEnabled,
        voiceAssistantEnabled:
            voiceAssistantEnabled ?? this.voiceAssistantEnabled,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
        legalAgreementAccepted:
            legalAgreementAccepted ?? this.legalAgreementAccepted,
        legalAgreementAcceptedAt:
            legalAgreementAcceptedAt ?? this.legalAgreementAcceptedAt,
        legalAgreementVersion:
            legalAgreementVersion ?? this.legalAgreementVersion,
        emergencyContactName:
            emergencyContactName ?? this.emergencyContactName,
        emergencyContactPhone:
            emergencyContactPhone ?? this.emergencyContactPhone,
        shakeSosEnabled: shakeSosEnabled ?? this.shakeSosEnabled,
        forceDemoSeed: forceDemoSeed ?? this.forceDemoSeed,
      );

  factory SettingsState.initial() {
    final box = LocalStorageService.instance.settings;
    final modeRaw = box.get(AppConstants.keyThemeMode) as String? ??
        box.get('theme_mode') as String?;
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == (modeRaw ?? 'system'),
      orElse: () => ThemeMode.system,
    );
    final atRaw = box.get(AppConstants.keyLegalAgreementAcceptedAt) as String?;
    return SettingsState(
      themeMode: mode,
      languageCode: (box.get(AppConstants.keyLanguage) as String?) ?? 'en',
      notificationsEnabled:
          (box.get(AppConstants.keyNotificationsEnabled) as bool?) ?? true,
      voiceAssistantEnabled:
          (box.get(AppConstants.keyVoiceAssistantEnabled) as bool?) ?? true,
      onboardingComplete:
          (box.get(AppConstants.keyOnboardingComplete) as bool?) ?? false,
      legalAgreementAccepted:
          (box.get(AppConstants.keyLegalAgreementAccepted) as bool?) ?? false,
      legalAgreementAcceptedAt: DateTime.tryParse(atRaw ?? ''),
      legalAgreementVersion:
          (box.get(AppConstants.keyLegalAgreementVersion) as String?) ?? '',
      emergencyContactName:
          (box.get(AppConstants.keyEmergencyContactName) as String?) ?? '',
      emergencyContactPhone:
          (box.get(AppConstants.keyEmergencyContactPhone) as String?) ?? '',
      shakeSosEnabled:
          (box.get(AppConstants.keyShakeSosEnabled) as bool?) ?? true,
      forceDemoSeed:
          (box.get(AppConstants.keyForceDemoSeed) as bool?) ?? false,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState.initial());

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await LocalStorageService.instance.settings.put(
      AppConstants.keyThemeMode,
      mode.name,
    );
  }

  Future<void> setLanguage(String code) async {
    state = state.copyWith(languageCode: code);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyLanguage, code);
  }

  Future<void> toggleNotifications(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyNotificationsEnabled, value);
  }

  Future<void> toggleVoice(bool value) async {
    state = state.copyWith(voiceAssistantEnabled: value);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyVoiceAssistantEnabled, value);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingComplete: true);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyOnboardingComplete, true);
  }

  /// Persists legal gate acceptance (terms, privacy, location, SOS, demo notice).
  Future<void> completeLegalAgreement() async {
    final now = DateTime.now().toUtc();
    const ver = AppConstants.legalAgreementCurrentVersion;
    final box = LocalStorageService.instance.settings;
    await box.put(AppConstants.keyLegalAgreementAccepted, true);
    await box.put(
      AppConstants.keyLegalAgreementAcceptedAt,
      now.toIso8601String(),
    );
    await box.put(AppConstants.keyLegalAgreementVersion, ver);
    state = state.copyWith(
      legalAgreementAccepted: true,
      legalAgreementAcceptedAt: now,
      legalAgreementVersion: ver,
    );
  }

  Future<void> setEmergencyContact(String name, String phone) async {
    state = state.copyWith(
      emergencyContactName: name.trim(),
      emergencyContactPhone: phone.trim(),
    );
    final box = LocalStorageService.instance.settings;
    await box.put(AppConstants.keyEmergencyContactName, name.trim());
    await box.put(AppConstants.keyEmergencyContactPhone, phone.trim());
  }

  Future<void> setShakeSosEnabled(bool value) async {
    state = state.copyWith(shakeSosEnabled: value);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyShakeSosEnabled, value);
  }

  /// Clears legal acceptance so [GoRouter] sends the user to `/legal-agreement`.
  Future<void> resetLegalAgreement() async {
    final box = LocalStorageService.instance.settings;
    await box.delete(AppConstants.keyLegalAgreementAccepted);
    await box.delete(AppConstants.keyLegalAgreementAcceptedAt);
    await box.delete(AppConstants.keyLegalAgreementVersion);
    state = state.copyWith(
      legalAgreementAccepted: false,
      legalAgreementAcceptedAt: null,
      legalAgreementVersion: '',
    );
  }

  Future<void> setForceDemoSeed(bool value) async {
    state = state.copyWith(forceDemoSeed: value);
    await LocalStorageService.instance.settings
        .put(AppConstants.keyForceDemoSeed, value);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) => SettingsNotifier(),
);

// ---- Auth -----------------------------------------------------------------

class AuthState {
  const AuthState({
    this.user,
    this.loading = false,
    this.error,
  });

  final AppUser? user;
  final bool loading;
  final String? error;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    bool? loading,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState(loading: true));

  final _repo = AuthRepository.instance;

  /// Completes when startup session validation finishes.
  Future<void> get initialized => _initFuture;
  late final Future<void> _initFuture = Future.microtask(_initialize);

  Future<void> _initialize() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final user = await _repo.initializeFromSession();
      state = AuthState(user: user, loading: false);
    } catch (e) {
      await _clearCachedUser();
      state = const AuthState(loading: false).copyWith(
        error: e.toString(),
        clearUser: true,
      );
    }
  }

  Future<void> _clearCachedUser() async {
    await _repo.clearCachedUser();
    await _repo.clearUserHiveData(null);
  }

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    final result = await _repo.signIn(email: email, password: password);
    return result.when(
      success: (user) {
        state = AuthState(user: user);
        return true;
      },
      failure: (f) {
        state = state.copyWith(loading: false, error: f.message);
        return false;
      },
    );
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    final res = await _repo.signUp(
      email: email,
      password: password,
      fullName: fullName,
      phoneNumber: phone,
    );
    return res.when(
      success: (user) {
        state = AuthState(user: user);
        return true;
      },
      failure: (f) {
        state = state.copyWith(loading: false, error: f.message);
        return false;
      },
    );
  }

  Future<void> signInAsGuest() async {
    final res = await _repo.signInAsGuest();
    res.when(
      success: (u) => state = AuthState(user: u),
      failure: (f) => state = state.copyWith(error: f.message),
    );
  }

  Future<bool> resetPassword(String email) async {
    state = state.copyWith(loading: true, clearError: true);
    final res = await _repo.resetPassword(email);
    return res.when(
      success: (_) {
        state = state.copyWith(loading: false);
        return true;
      },
      failure: (f) {
        state = state.copyWith(loading: false, error: f.message);
        return false;
      },
    );
  }

  Future<void> signOut() async {
    final userId = state.user?.id;
    state = state.copyWith(loading: true, clearError: true);
    await _repo.signOut(userId: userId);
    state = const AuthState();
    _navigateToLogin();
  }

  void _navigateToLogin() {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      GoRouter.of(context).go('/login');
    }
  }

  void awardPoints(int points) {
    final u = state.user;
    if (u == null) return;
    state = state.copyWith(
      user: u.copyWith(loyaltyPoints: u.loyaltyPoints + points),
    );
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authProvider).user;
});
