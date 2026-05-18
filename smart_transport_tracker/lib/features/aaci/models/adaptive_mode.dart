import 'package:flutter/material.dart';

enum AdaptiveMode { normal, lowData, lowPower, offline }

extension AdaptiveModeX on AdaptiveMode {
  String get label => switch (this) {
        AdaptiveMode.normal => 'Normal',
        AdaptiveMode.lowData => 'Low Data',
        AdaptiveMode.lowPower => 'Battery Saver',
        AdaptiveMode.offline => 'Offline',
      };

  IconData get icon => switch (this) {
        AdaptiveMode.normal => Icons.tune_rounded,
        AdaptiveMode.lowData => Icons.signal_cellular_alt_1_bar_rounded,
        AdaptiveMode.lowPower => Icons.battery_saver_rounded,
        AdaptiveMode.offline => Icons.wifi_off_rounded,
      };

  Duration get vehicleRefreshInterval => switch (this) {
        AdaptiveMode.normal => const Duration(seconds: 10),
        AdaptiveMode.lowData => const Duration(seconds: 30),
        AdaptiveMode.lowPower => const Duration(seconds: 45),
        AdaptiveMode.offline => const Duration(minutes: 5),
      };

  // Context engine sampling interval is 3x slower than vehicle refresh
  Duration get contextSampleInterval => switch (this) {
        AdaptiveMode.normal => const Duration(seconds: 30),
        AdaptiveMode.lowData => const Duration(seconds: 90),
        AdaptiveMode.lowPower => const Duration(minutes: 2),
        AdaptiveMode.offline => const Duration(minutes: 10),
      };

  bool get suppressAnimations =>
      this == AdaptiveMode.lowPower || this == AdaptiveMode.offline;

  bool get cacheAggressively => this != AdaptiveMode.normal;
}
