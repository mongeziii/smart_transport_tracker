import 'package:equatable/equatable.dart';

/// Categories of intents the AI engine can recognize.
enum AssistantIntent {
  greeting,
  help,
  routeQuery,
  fareQuery,
  delayQuery,
  nearbyStops,
  weatherImpact,
  vehicleAvailability,
  trafficCondition,
  bestTravelTime,
  favoriteRoute,
  ticketInfo,
  unknown,
}

extension AssistantIntentX on AssistantIntent {
  String get label => switch (this) {
        AssistantIntent.greeting => 'Greeting',
        AssistantIntent.help => 'Help',
        AssistantIntent.routeQuery => 'Route',
        AssistantIntent.fareQuery => 'Fare',
        AssistantIntent.delayQuery => 'Delay',
        AssistantIntent.nearbyStops => 'Nearby stops',
        AssistantIntent.weatherImpact => 'Weather',
        AssistantIntent.vehicleAvailability => 'Vehicles',
        AssistantIntent.trafficCondition => 'Traffic',
        AssistantIntent.bestTravelTime => 'Best time',
        AssistantIntent.favoriteRoute => 'Favorites',
        AssistantIntent.ticketInfo => 'Tickets',
        AssistantIntent.unknown => 'General',
      };
}

/// The full response produced by the rule-based AI engine.
class AssistantResponse extends Equatable {
  const AssistantResponse({
    required this.text,
    required this.intent,
    required this.confidence,
    this.suggestions = const [],
  });

  final String text;
  final AssistantIntent intent;
  /// 0..1 confidence the rule-based engine has in its match.
  final double confidence;
  /// Quick-reply suggestions to render after this message.
  final List<String> suggestions;

  @override
  List<Object?> get props => [text, intent, confidence, suggestions];
}
