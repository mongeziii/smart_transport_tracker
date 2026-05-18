import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';

/// Wraps Hive + SharedPreferences so the rest of the app uses a
/// single key/value-style API for offline caching and settings.
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  late SharedPreferences _prefs;
  bool _initialized = false;

  Box get settings => Hive.box(AppConstants.boxSettings);
  Box get favorites => Hive.box(AppConstants.boxFavorites);
  Box get tickets => Hive.box(AppConstants.boxTickets);
  Box get routes => Hive.box(AppConstants.boxRoutes);
  Box get user => Hive.box(AppConstants.boxUser);

  SharedPreferences get prefs => _prefs;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Hive.initFlutter();
      await Future.wait([
        Hive.openBox(AppConstants.boxSettings),
        Hive.openBox(AppConstants.boxFavorites),
        Hive.openBox(AppConstants.boxTickets),
        Hive.openBox(AppConstants.boxRoutes),
        Hive.openBox(AppConstants.boxUser),
        Hive.openBox(AppConstants.boxAaciSessions),
        Hive.openBox(AppConstants.boxAaciCache),
      ]);
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
      AppLogger.i('Local storage ready.');
    } catch (e, st) {
      AppLogger.e('Local storage init failed.', e, st);
    }
  }

  // --- Convenience helpers ---------------------------------------------------

  T? read<T>(String box, String key) {
    try {
      return Hive.box(box).get(key) as T?;
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String box, String key, Object? value) async {
    try {
      await Hive.box(box).put(key, value);
    } catch (e, st) {
      AppLogger.e('Hive write failed: $box/$key', e, st);
    }
  }

  Future<void> remove(String box, String key) async {
    try {
      await Hive.box(box).delete(key);
    } catch (e, st) {
      AppLogger.e('Hive remove failed: $box/$key', e, st);
    }
  }

  Box getBox(String name) => Hive.box(name);

  Future<void> clearBox(String name) async {
    try {
      await Hive.box(name).clear();
    } catch (e, st) {
      AppLogger.e('Hive clearBox failed: $name', e, st);
    }
  }

  Future<void> clearAll() async {
    for (final name in [
      AppConstants.boxSettings,
      AppConstants.boxFavorites,
      AppConstants.boxTickets,
      AppConstants.boxRoutes,
      AppConstants.boxUser,
    ]) {
      await Hive.box(name).clear();
    }
    await _prefs.clear();
  }
}
