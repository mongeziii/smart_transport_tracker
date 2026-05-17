import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../repositories/tickets_repository.dart';
import '../../services/routing_service.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.trip});

  final PaymentTripContext trip;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _cardSelected = true;
  bool _submitting = false;

  PaymentTripContext get _t => widget.trip;

  IconData _transportIcon(String t) {
    return switch (t) {
      'bus' => Icons.directions_bus_rounded,
      'minibus' => Icons.airport_shuttle_rounded,
      'rapid' => Icons.train_rounded,
      _ => Icons.local_taxi_rounded,
    };
  }

  Future<void> _confirm() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _submitting = true);
    try {
      final method = _cardSelected ? 'card' : 'cash';
      final ticket = await TicketsRepository.instance.purchaseTicket(
        userId: user.id,
        routeName: _t.routeTitle,
        origin: _t.origin,
        destination: _t.destination,
        fare: _t.plan.fare,
        transportType: _t.plan.transportType,
        paymentMethod: method,
      );
      ref.invalidate(userTicketsProvider);
      ref.read(authProvider.notifier).awardPoints(AppConstants.pointsPerTrip);
      if (!mounted) return;
      context.pushReplacement('/home/booking-confirmation', extra: ticket);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _t.plan;
    final breakdown = RoutingService.fareBreakdown(
      distanceKm: plan.distanceKm,
      transportType: plan.transportType,
    );

    final confirmLabel = _cardSelected
        ? 'Confirm & Pay ${Formatters.currency(plan.fare)}'
        : 'Confirm booking';

    return Scaffold(
      backgroundColor: AppThemeColors.bgPage,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppThemeColors.navyPrimary,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                      onPressed: () => context.pop(),
                    ),
                    const Expanded(
                      child: Text(
                        'Confirm trip',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _TripSummaryCard(
              trip: _t,
              transportIcon: _transportIcon(plan.transportType),
            ),
          ),
          Expanded(
            child: Container(
              color: AppThemeColors.bgPage,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Payment method',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppThemeColors.textSecondary,
                      ),
                    ),
                  ),
                  _PaymentOption(
                    selected: _cardSelected,
                    onTap: () => setState(() => _cardSelected = true),
                    borderSelected: AppThemeColors.navyPrimary,
                    leadingBg: AppThemeColors.infoBg,
                    leadingIcon: Icons.credit_card_rounded,
                    leadingColor: AppThemeColors.infoText,
                    title: 'Card payment',
                    subtitle: 'Charged to your saved card',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppThemeColors.infoBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'VISA',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppThemeColors.infoText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PaymentOption(
                    selected: !_cardSelected,
                    onTap: () => setState(() => _cardSelected = false),
                    borderSelected: AppThemeColors.successText,
                    leadingBg: AppThemeColors.successBg,
                    leadingIcon: Icons.payments_rounded,
                    leadingColor: AppThemeColors.successText,
                    title: 'Cash',
                    subtitle: 'Pay the driver when you board',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppThemeColors.successBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'No fees',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppThemeColors.successText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppThemeColors.bgCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppThemeColors.borderLight),
                    ),
                    child: ExpansionTile(
                      title: const Text(
                        'Fare breakdown',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      initiallyExpanded: true,
                      childrenPadding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        _FareRow(
                          label: 'Base fare',
                          value: Formatters.currency(breakdown.base),
                        ),
                        const SizedBox(height: 8),
                        _FareRow(
                          label: 'Distance',
                          value: Formatters.currency(breakdown.distance),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(height: 1),
                        ),
                        _FareRow(
                          label: 'Total',
                          value: Formatters.currency(plan.fare),
                          emphasize: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _submitting ? null : _confirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: _cardSelected
                        ? AppColors.primary
                        : AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          confirmLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripSummaryCard extends StatelessWidget {
  const _TripSummaryCard({
    required this.trip,
    required this.transportIcon,
  });

  final PaymentTripContext trip;
  final IconData transportIcon;

  @override
  Widget build(BuildContext context) {
    final plan = trip.plan;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(transportIcon, color: Colors.white70, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  trip.routeTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 12,
                height: 52,
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: CustomPaint(
                        painter: _DashPainter(color: Colors.white54),
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.origin,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      trip.destination,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Formatters.currency(plan.fare),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  Formatters.distance(plan.distanceMeters),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppThemeColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  Formatters.duration(plan.duration),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppThemeColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, y + 4),
        paint,
      );
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.selected,
    required this.onTap,
    required this.borderSelected,
    required this.leadingBg,
    required this.leadingIcon,
    required this.leadingColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final bool selected;
  final VoidCallback onTap;
  final Color borderSelected;
  final Color leadingBg;
  final IconData leadingIcon;
  final Color leadingColor;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppThemeColors.bgCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? borderSelected : AppThemeColors.borderLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: leadingBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(leadingIcon, color: leadingColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppThemeColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppThemeColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _FareRow extends StatelessWidget {
  const _FareRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasize ? 16 : 14,
      fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
      color: AppThemeColors.textPrimary,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
