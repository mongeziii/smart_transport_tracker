import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../services/local_storage_service.dart';

// ---- Settings -------------------------------------------------------------

class SettingsState {
  const SettingsState({
    required this.themeMode,
    required this.languageCode,
    required this.notificationsEnabled,
    required this.voiceAssistantEnabled,
    required this.onboardingComplete,
  });

  final ThemeMode themeMode;
  final String languageCode;
  final bool notificationsEnabled;
  final bool voiceAssistantEnabled;
  final bool onboardingComplete;

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? notificationsEnabled,
    bool? voiceAssistantEnabled,
    bool? onboardingComplete,
  }) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        languageCode: languageCode ?? this.languageCode,
        notificationsEnabled:
            notificationsEnabled ?? this.notificationsEnabled,
        voiceAssistantEnabled:
            voiceAssistantEnabled ?? this.voiceAssistantEnabled,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      );

  factory SettingsState.initial() {
    final box = LocalStorageService.instance.settings;
    final modeRaw = box.get(AppConstants.keyThemeMode) as String?;
    final mode = switch (modeRaw) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    return SettingsState(
      themeMode: mode,
      languageCode: (box.get(AppConstants.keyLanguage) as String?) ?? 'en',
      notificationsEnabled:
          (box.get(AppConstants.keyNotificationsEnabled) as bool?) ?? true,
      voiceAssistantEnabled:
          (box.get(AppConstants.keyVoiceAssistantEnabled) as bool?) ?? true,
      onboardingComplete:
          (box.get(AppConstants.keyOnboardingComplete) as bool?) ?? false,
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
  AuthNotifier() : super(const AuthState()) {
    final cached = AuthRepository.instance.cachedUser();
    state = AuthState(user: cached);
  }

  final _repo = AuthRepository.instance;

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
    await _repo.signOut();
    state = const AuthState();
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
