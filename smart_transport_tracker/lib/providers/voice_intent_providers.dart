import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bumped to request [TicketsScreen] to scroll the next active booking into view.
final ticketsScrollSignalProvider = StateProvider<int>((ref) => 0);

/// Brief visual pulse for favorites (voice + map) after “highlight favorites”.
final voiceFavoritePulseProvider = StateProvider<bool>((ref) => false);
