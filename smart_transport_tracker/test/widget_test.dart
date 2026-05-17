import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_transport_tracker/screens/onboarding/splash_screen.dart';

void main() {
  testWidgets('SplashScreen renders app branding', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SplashScreen(),
        ),
      ),
    );

    expect(find.text('Smart Transport'), findsOneWidget);
    expect(find.byIcon(Icons.directions_bus_filled_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
