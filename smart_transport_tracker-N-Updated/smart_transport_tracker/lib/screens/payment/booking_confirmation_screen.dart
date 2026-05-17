import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../services/demo_wallet_service.dart';
import '../../widgets/common/common_widgets.dart';

/// Shown after a successful purchase. Receives [Ticket] via GoRouter `extra`
/// on route `/home/booking-confirmation`.
class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({super.key, required this.ticket});

  final Ticket ticket;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  double _checkScale = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _checkScale = 1.0);
      final t = widget.ticket;
      if (t.paymentMethod.toLowerCase() == 'card') {
        unawaited(
          DemoWalletService.debitOnceForTicket(ticketId: t.id, fare: t.fare),
        );
      }
    });
  }

  bool get _isCash =>
      widget.ticket.paymentMethod.toLowerCase() == 'cash';

  IconData _transportIcon(String t) {
    return switch (t) {
      'bus' => Icons.directions_bus_rounded,
      'minibus' => Icons.airport_shuttle_rounded,
      'rapid' => Icons.train_rounded,
      _ => Icons.local_taxi_rounded,
    };
  }

  void _copyReference(String ref) {
    Clipboard.setData(ClipboardData(text: ref));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final when = t.purchasedAt ?? DateTime.now();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Booking confirmed'),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.go('/home'),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: PremiumCard(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                      radius: 24,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                        const SizedBox(height: 36),
                        Center(
                          child: AnimatedScale(
                            scale: _checkScale,
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutCubic,
                            child: Container(
                              height: 80,
                              width: 80,
                              decoration: BoxDecoration(
                                color: AppThemeColors.successBg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppThemeColors.successText,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: AppColors.success,
                                size: 44,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Booking confirmed!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                            color: AppThemeColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppThemeColors.bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppThemeColors.borderLight),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  t.bookingReference,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primary,
                                  ),
                                ),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  tooltip: 'Copy reference',
                                  onPressed: () =>
                                      _copyReference(t.bookingReference),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    color: AppThemeColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppThemeColors.bgCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppThemeColors.borderLight),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _transportIcon(t.transportType),
                                    color: AppThemeColors.infoText,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      t.routeName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: AppThemeColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${t.origin ?? '—'} → ${t.destination ?? '—'}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppThemeColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${Formatters.shortDate(when)} · ${Formatters.time(when)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppThemeColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_isCash)
                                const _MethodChip(
                                  label: 'CASH',
                                  bg: AppThemeColors.successBg,
                                  fg: AppThemeColors.successText,
                                )
                              else
                                const _MethodChip(
                                  label: 'CARD',
                                  bg: AppThemeColors.infoBg,
                                  fg: AppThemeColors.infoText,
                                ),
                              const SizedBox(height: 12),
                              Text(
                                Formatters.currency(t.fare),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: AppThemeColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_isCash)
                          _ContextBanner(
                            background: AppThemeColors.warningBg,
                            borderColor: AppThemeColors.warningText.withValues(alpha: 0.35),
                            icon: Icons.info_outline_rounded,
                            iconColor: AppThemeColors.warningText,
                            text:
                                'Show reference to driver. Have ${Formatters.currency(t.fare)} ready.',
                          )
                        else
                          _ContextBanner(
                            background: AppThemeColors.successBg,
                            borderColor: AppThemeColors.successText.withValues(alpha: 0.35),
                            icon: Icons.check_circle_outline_rounded,
                            iconColor: AppThemeColors.successText,
                            text:
                                'Payment confirmed. Fare charged.',
                          ),
                      ],
                    ),
                  ),
                ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => context.go('/home/history'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppThemeColors.textSecondary,
                      side: const BorderSide(color: AppThemeColors.borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('View all bookings'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => context.go('/home'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Back to home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  const _MethodChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w500,
            fontSize: 10,
          ),
        ),
      ),
    );
  }
}

class _ContextBanner extends StatelessWidget {
  const _ContextBanner({
    required this.background,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  final Color background;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                color: AppThemeColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
