import '../models/transport_context.dart';

/// Provides a synthetic transport context so the chatbot can run
/// without any real backend or network calls. Replace by a live
/// repository when integrating with the main app.
class DemoTransportDataService {
  DemoTransportDataService._();
  static final DemoTransportDataService instance = DemoTransportDataService._();

  static const _routes = <RouteData>[
    RouteData(
      id: '11111111-1111-1111-1111-111111111111',
      name: 'Route M1',
      origin: 'Durban Station',
      destination: 'Umlazi Mega City',
      transportType: 'minibus',
      baseFare: 18.00,
      distanceKm: 22.0,
      durationMin: 45,
    ),
    RouteData(
      id: '22222222-2222-2222-2222-222222222222',
      name: 'Route B2',
      origin: 'Durban Station',
      destination: 'Gateway Mall',
      transportType: 'bus',
      baseFare: 25.00,
      distanceKm: 18.5,
      durationMin: 35,
    ),
    RouteData(
      id: '33333333-3333-3333-3333-333333333333',
      name: 'Route T3',
      origin: 'Durban Station',
      destination: 'Pinetown CBD',
      transportType: 'taxi',
      baseFare: 20.00,
      distanceKm: 17.0,
      durationMin: 40,
    ),
    RouteData(
      id: '44444444-4444-4444-4444-444444444444',
      name: 'Route D5',
      origin: 'Durban Station',
      destination: 'uShaka Marine World',
      transportType: 'rapid',
      baseFare: 12.00,
      distanceKm: 4.0,
      durationMin: 15,
    ),
  ];

  static const _stops = <StopData>[
    StopData(
      name: 'Durban Station',
      latitude: -29.8587,
      longitude: 31.0218,
      description: 'Main transport hub',
    ),
    StopData(
      name: 'Gateway Mall',
      latitude: -29.7250,
      longitude: 31.0680,
      description: 'Umhlanga shopping district',
    ),
    StopData(
      name: 'Workshop Mall',
      latitude: -29.8550,
      longitude: 31.0270,
      description: 'CBD shopping centre',
    ),
    StopData(
      name: 'uShaka Marine World',
      latitude: -29.8675,
      longitude: 31.0445,
      description: 'Beachfront attraction',
    ),
  ];

  TransportContext currentContext({String? userName}) {
    final hour = DateTime.now().hour;
    final isPeak = (hour >= 6 && hour <= 9) || (hour >= 16 && hour <= 19);
    return TransportContext(
      routes: _routes,
      stops: _stops,
      weatherCondition: 'Clear',
      temperatureC: 22,
      activeAlerts: isPeak ? 1 : 0,
      userName: userName,
    );
  }
}
