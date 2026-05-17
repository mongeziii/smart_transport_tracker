import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/transport_models.dart';
import '../../providers/data_providers.dart';
import 'booking_confirmation_screen.dart';

/// Loads a [Ticket] for `/home/booking/:id` using [bookingTicketByRefProvider]
/// (user ticket cache first, then repository).
class BookingDeepLinkScreen extends ConsumerWidget {
  const BookingDeepLinkScreen({super.key, required this.bookingRef});

  final String bookingRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTicket = ref.watch(bookingTicketByRefProvider(bookingRef));

    return asyncTicket.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Booking')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Could not load booking: $e'),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Back to home'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (ticket) {
        if (ticket == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Booking')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Booking not found'),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('Back to home'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return BookingConfirmationScreen(ticket: ticket);
      },
    );
  }
}
