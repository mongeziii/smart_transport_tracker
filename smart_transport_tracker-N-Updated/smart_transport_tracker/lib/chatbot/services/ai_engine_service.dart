import 'dart:math';

import '../models/assistant_response.dart';
import '../models/transport_context.dart';

/// Rule-based AI engine. Detects intent from a free-text query, then
/// generates a grounded response using whatever [TransportContext] is
/// available. Designed to be replaced by a real LLM call later — every
/// method on this class would map cleanly onto a tool call.
class AIEngineService {
  AIEngineService._();
  static final AIEngineService instance = AIEngineService._();

  final _rand = Random();

  /// Keyword tables per intent. Order matters: more specific intents
  /// come first to win ties.
  static const _intentKeywords = <AssistantIntent, List<String>>{
    AssistantIntent.greeting: [
      'hi', 'hello', 'hey', 'sawubona', 'molo', 'good morning',
      'good afternoon', 'good evening', 'howzit', 'yebo'
    ],
    AssistantIntent.help: [
      'help', 'what can you do', 'how do you work', 'commands',
      'features', 'capabilities'
    ],
    AssistantIntent.fareQuery: [
      'fare', 'cost', 'price', 'how much', 'cheap', 'cheapest',
      'expensive', 'pay', 'r '
    ],
    AssistantIntent.delayQuery: [
      'delay', 'delays', 'late', 'slow', 'congestion', 'jam', 'stuck'
    ],
    AssistantIntent.nearbyStops: [
      'nearby', 'closest', 'near me', 'stop near', 'stops around',
      'nearest stop', 'nearest taxi rank'
    ],
    AssistantIntent.weatherImpact: [
      'weather', 'rain', 'raining', 'storm', 'wind', 'hot', 'cold',
      'sunny', 'cloudy'
    ],
    AssistantIntent.vehicleAvailability: [
      'available', 'vehicle', 'taxi available', 'bus coming',
      'next bus', 'next taxi', 'how many'
    ],
    AssistantIntent.trafficCondition: [
      'traffic', 'busy', 'congested', 'road', 'highway', 'm4', 'n2', 'n3'
    ],
    AssistantIntent.bestTravelTime: [
      'best time', 'when should i', 'peak hour', 'off peak',
      'avoid traffic', 'less busy'
    ],
    AssistantIntent.favoriteRoute: [
      'favorite', 'favourite', 'saved route', 'my routes', 'usual route'
    ],
    AssistantIntent.ticketInfo: [
      'ticket', 'qr', 'scan', 'buy ticket', 'cancel ticket',
      'refund', 'my tickets'
    ],
    AssistantIntent.routeQuery: [
      'route', 'go to', 'travel to', 'how do i get to', 'directions',
      'fastest', 'transport to', 'get to', 'reach', 'find transport'
    ],
  };

  /// Generates a smart greeting based on the time of day and user name.
  String greet({String? userName}) {
    final hour = DateTime.now().hour;
    final greeting = switch (hour) {
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    final name = userName == null || userName.isEmpty ? '' : ', $userName';
    return '$greeting$name 👋 Where would you like to travel today?';
  }

  /// Main entry: takes a free-text query, returns a structured response.
  AssistantResponse generate(String query, TransportContext ctx) {
    final cleaned = query.trim().toLowerCase();
    if (cleaned.isEmpty) {
      return const AssistantResponse(
        text: 'Ask me anything about routes, fares, delays, or stops.',
        intent: AssistantIntent.help,
        confidence: 1.0,
        suggestions: ['Nearest taxi', 'Route delays', 'Cheapest route'],
      );
    }
    final match = _detectIntent(cleaned);
    return _respond(match.intent, cleaned, ctx, match.confidence);
  }

  // ---- Intent detection ----------------------------------------------------

  ({AssistantIntent intent, double confidence}) _detectIntent(String query) {
    var best = AssistantIntent.unknown;
    var bestScore = 0;
    var totalMatches = 0;

    _intentKeywords.forEach((intent, keywords) {
      var score = 0;
      for (final kw in keywords) {
        if (query.contains(kw)) {
          score += kw.split(' ').length; // multi-word matches weight more
          totalMatches++;
        }
      }
      if (score > bestScore) {
        best = intent;
        bestScore = score;
      }
    });

    if (bestScore == 0) {
      return (intent: AssistantIntent.unknown, confidence: 0.35);
    }
    // Confidence climbs with score but is capped at 0.95 to leave room
    // for a real model to outperform later.
    final confidence = (0.55 + bestScore * 0.08 + totalMatches * 0.02)
        .clamp(0.55, 0.95);
    return (intent: best, confidence: confidence.toDouble());
  }

  // ---- Response generation -------------------------------------------------

  AssistantResponse _respond(
    AssistantIntent intent,
    String query,
    TransportContext ctx,
    double confidence,
  ) {
    return switch (intent) {
      AssistantIntent.greeting => AssistantResponse(
          text: greet(userName: ctx.userName),
          intent: intent,
          confidence: confidence,
          suggestions: _commonSuggestions(),
        ),
      AssistantIntent.help => AssistantResponse(
          text:
              'I can help you with:\n• Route directions\n• Fare estimates\n• Live delays\n• Nearby stops\n• Weather impact\n• Vehicle availability\n• Ticket info\n\nJust ask in plain English or isiZulu.',
          intent: intent,
          confidence: confidence,
          suggestions: _commonSuggestions(),
        ),
      AssistantIntent.routeQuery => _routeResponse(query, ctx, confidence),
      AssistantIntent.fareQuery => _fareResponse(query, ctx, confidence),
      AssistantIntent.delayQuery => _delayResponse(ctx, confidence),
      AssistantIntent.nearbyStops => _nearbyStopsResponse(ctx, confidence),
      AssistantIntent.weatherImpact => _weatherResponse(ctx, confidence),
      AssistantIntent.vehicleAvailability =>
        _vehicleResponse(query, ctx, confidence),
      AssistantIntent.trafficCondition => _trafficResponse(ctx, confidence),
      AssistantIntent.bestTravelTime => _bestTimeResponse(confidence),
      AssistantIntent.favoriteRoute => AssistantResponse(
          text:
              'Open your Favorites from the Home screen to see saved routes. Want me to suggest a frequent one?',
          intent: intent,
          confidence: confidence,
          suggestions: ['CBD to Gateway', 'CBD to Umlazi', 'CBD to Pinetown'],
        ),
      AssistantIntent.ticketInfo => AssistantResponse(
          text:
              'You can buy a QR ticket from the route planner, view it under My Tickets, and scan it at boarding. Tickets remain valid for 4 hours after purchase.',
          intent: intent,
          confidence: confidence,
          suggestions: ['Buy a ticket', 'Cancel a ticket', 'Scan a ticket'],
        ),
      AssistantIntent.unknown => AssistantResponse(
          text:
              "I'm not sure I understood that — but I can help with routes, fares, delays, stops, weather, traffic, vehicles, or tickets. Try one of the suggestions below.",
          intent: intent,
          confidence: confidence,
          suggestions: _commonSuggestions(),
        ),
    };
  }

  // ---- Specific generators -------------------------------------------------

  AssistantResponse _routeResponse(
    String q,
    TransportContext ctx,
    double conf,
  ) {
    final route = _bestRouteMatch(q, ctx);
    if (route == null) {
      return AssistantResponse(
        text:
            'Tell me your destination and I will find the fastest route — for example, "transport to Gateway Mall".',
        intent: AssistantIntent.routeQuery,
        confidence: conf * 0.7,
        suggestions: _destinationSuggestions(ctx),
      );
    }
    final eta = _etaWithJitter(route.durationMin);
    return AssistantResponse(
      text:
          'The fastest route to ${route.destination} is ${route.name} (${route.transportType}). Estimated travel time: $eta min. Distance: ${route.distanceKm.toStringAsFixed(1)} km.',
      intent: AssistantIntent.routeQuery,
      confidence: conf,
      suggestions: [
        'Fare for ${route.name}',
        'Delays on ${route.name}',
        'Buy ticket'
      ],
    );
  }

  AssistantResponse _fareResponse(
    String q,
    TransportContext ctx,
    double conf,
  ) {
    final route = _bestRouteMatch(q, ctx);
    if (route == null) {
      final avg = ctx.routes.isEmpty
          ? 18.0
          : ctx.routes.map((r) => r.baseFare).reduce((a, b) => a + b) /
              ctx.routes.length;
      return AssistantResponse(
        text:
            'Fares typically range between R10 and R30 in the Durban metro. Tell me the destination and I will quote a specific one. Average: R${avg.toStringAsFixed(2)}.',
        intent: AssistantIntent.fareQuery,
        confidence: conf * 0.7,
        suggestions: _destinationSuggestions(ctx),
      );
    }
    final isPeak = _isPeakHour();
    final fare = isPeak ? route.baseFare * 1.25 : route.baseFare;
    final peakNote = isPeak ? ' (peak-hour surcharge applied)' : '';
    return AssistantResponse(
      text:
          'The estimated fare to ${route.destination} on ${route.name} is R${fare.toStringAsFixed(2)}$peakNote.',
      intent: AssistantIntent.fareQuery,
      confidence: conf,
      suggestions: [
        'Cheaper option',
        'Buy ticket',
        'Fastest route',
      ],
    );
  }

  AssistantResponse _delayResponse(TransportContext ctx, double conf) {
    if (ctx.activeAlerts > 0) {
      return AssistantResponse(
        text:
            'There ${ctx.activeAlerts == 1 ? "is" : "are"} ${ctx.activeAlerts} active alert${ctx.activeAlerts == 1 ? "" : "s"} on the network. Heavy traffic typically affects the M4 and N2 during peak hours. Open the Alerts screen for full details.',
        intent: AssistantIntent.delayQuery,
        confidence: conf,
        suggestions: ['Show alerts', 'Best time to travel', 'Alternative routes'],
      );
    }
    final isPeak = _isPeakHour();
    return AssistantResponse(
      text: isPeak
          ? 'You are travelling during peak hour — expect minor delays of 10–15 minutes on busy corridors.'
          : 'Network conditions look normal. No major delays reported on Durban routes.',
      intent: AssistantIntent.delayQuery,
      confidence: conf,
      suggestions: ['Best time to travel', 'Traffic now', 'Nearby stops'],
    );
  }

  AssistantResponse _nearbyStopsResponse(TransportContext ctx, double conf) {
    if (ctx.stops.isEmpty) {
      return AssistantResponse(
        text:
            'I need location access to find stops near you. Once enabled, I will list the closest ones with walking distance.',
        intent: AssistantIntent.nearbyStops,
        confidence: conf * 0.6,
        suggestions: ['Enable location', 'Show map', 'Plan a route'],
      );
    }
    final list = ctx.stops.take(3).map((s) => '• ${s.name}').join('\n');
    return AssistantResponse(
      text:
          'The closest stops to you are:\n$list\n\nTap Live Tracking to see vehicles approaching them.',
      intent: AssistantIntent.nearbyStops,
      confidence: conf,
      suggestions: ['Show on map', 'Plan a route', 'Next vehicle'],
    );
  }

  AssistantResponse _weatherResponse(TransportContext ctx, double conf) {
    final cond = ctx.weatherCondition ?? 'Clear';
    final temp = ctx.temperatureC?.toStringAsFixed(0) ?? '22';
    final advice = _weatherAdvice(cond);
    return AssistantResponse(
      text: 'Current conditions: $cond, ${temp}°C. $advice',
      intent: AssistantIntent.weatherImpact,
      confidence: conf,
      suggestions: ['Delays today', 'Best time to travel', 'Plan a route'],
    );
  }

  AssistantResponse _vehicleResponse(
    String q,
    TransportContext ctx,
    double conf,
  ) {
    final route = _bestRouteMatch(q, ctx);
    final count = 2 + _rand.nextInt(6);
    final mins = 3 + _rand.nextInt(10);
    if (route != null) {
      return AssistantResponse(
        text:
            'There are roughly $count vehicles operating on ${route.name} right now. The next one is about $mins minutes away.',
        intent: AssistantIntent.vehicleAvailability,
        confidence: conf,
        suggestions: ['Buy ticket', 'Show on map', 'Fare estimate'],
      );
    }
    return AssistantResponse(
      text:
          'Plenty of vehicles are circulating across the metro. The next available one near you is about $mins minutes away.',
      intent: AssistantIntent.vehicleAvailability,
      confidence: conf,
      suggestions: ['Nearest taxi', 'Show map', 'Plan a route'],
    );
  }

  AssistantResponse _trafficResponse(TransportContext ctx, double conf) {
    final isPeak = _isPeakHour();
    final base = isPeak
        ? 'Traffic is heavier than usual — expect slowdowns on M4 north and N3 west.'
        : 'Traffic is flowing well across the metro right now.';
    final weather = ctx.weatherCondition?.toLowerCase();
    final rainAdd = (weather != null && weather.contains('rain'))
        ? ' Rain is causing additional caution on the M4.'
        : '';
    return AssistantResponse(
      text: '$base$rainAdd',
      intent: AssistantIntent.trafficCondition,
      confidence: conf,
      suggestions: ['Delays today', 'Best time to travel', 'Plan a route'],
    );
  }

  AssistantResponse _bestTimeResponse(double conf) {
    return AssistantResponse(
      text:
          'For the smoothest trip, travel before 06:30 or between 10:00 and 15:00. Avoid 07:00–09:00 and 16:30–18:30 when peak congestion builds up.',
      intent: AssistantIntent.bestTravelTime,
      confidence: conf,
      suggestions: ['Plan a route', 'Delays today', 'Cheapest route'],
    );
  }

  // ---- Helpers -------------------------------------------------------------

  RouteData? _bestRouteMatch(String query, TransportContext ctx) {
    if (ctx.routes.isEmpty) return null;
    RouteData? best;
    var bestScore = 0;
    for (final r in ctx.routes) {
      var score = 0;
      if (query.contains(r.destination.toLowerCase())) score += 3;
      if (query.contains(r.origin.toLowerCase())) score += 2;
      if (query.contains(r.transportType.toLowerCase())) score += 1;
      // Lightweight fuzzy: any token of the destination present?
      for (final token in r.destination.toLowerCase().split(' ')) {
        if (token.length > 3 && query.contains(token)) score += 1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = r;
      }
    }
    return bestScore >= 1 ? best : null;
  }

  int _etaWithJitter(int baseMin) {
    final jitter = _rand.nextInt(6) - 3; // -3..+2
    return (baseMin + jitter).clamp(2, 120);
  }

  bool _isPeakHour() {
    final h = DateTime.now().hour;
    return (h >= 6 && h <= 9) || (h >= 16 && h <= 19);
  }

  String _weatherAdvice(String condition) {
    final c = condition.toLowerCase();
    if (c.contains('rain') || c.contains('storm')) {
      return 'Expect minor delays — wet roads slow taxis and increase congestion on the M4.';
    }
    if (c.contains('clear') || c.contains('sun')) {
      return 'Great conditions for travel. No weather-related disruptions expected.';
    }
    if (c.contains('cloud')) {
      return 'Mostly fine for travel — keep an eye on the forecast in case of rain later.';
    }
    return 'No significant weather impact expected.';
  }

  List<String> _commonSuggestions() => const [
        'Nearest taxi',
        'Route delays',
        'Cheapest route',
        'Weather today',
      ];

  List<String> _destinationSuggestions(TransportContext ctx) {
    if (ctx.routes.isEmpty) {
      return const ['Gateway Mall', 'Umlazi', 'Pinetown', 'uShaka'];
    }
    return ctx.routes
        .take(4)
        .map((r) => 'Transport to ${r.destination}')
        .toList();
  }
}
