import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Rounded planner surface: From / To, optional date, primary CTA.
class TripPlannerCard extends StatelessWidget {
  const TripPlannerCard({
    super.key,
    required this.fromController,
    required this.toController,
    required this.tripDateLabel,
    required this.onPickDate,
    required this.onFromFieldTap,
    required this.onFromTextChanged,
    required this.onSwap,
    required this.onFindRoutes,
    required this.planning,
  });

  final TextEditingController fromController;
  final TextEditingController toController;
  final String tripDateLabel;
  final VoidCallback onPickDate;
  final VoidCallback onFromFieldTap;
  final ValueChanged<String> onFromTextChanged;
  final VoidCallback onSwap;
  final VoidCallback onFindRoutes;
  final bool planning;

  static const Color _navyCta = AppThemeColors.navyPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? theme.colorScheme.surfaceContainerHigh : Colors.white;
    final shadow = isDark
        ? Colors.black.withValues(alpha: 0.45)
        : AppThemeColors.navyPrimary.withValues(alpha: 0.08);

    return Material(
      color: cardBg,
      elevation: 0,
      shadowColor: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: shadow,
              blurRadius: 28,
              offset: const Offset(0, 14),
              spreadRadius: -8,
            ),
          ],
          border: Border.all(
            color: isDark
                ? theme.dividerColor.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Trip details',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: fromController,
              readOnly: true,
              onTap: onFromFieldTap,
              onChanged: onFromTextChanged,
              decoration: const InputDecoration(
                labelText: 'From',
                prefixIcon: Icon(Icons.trip_origin_rounded),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Material(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  onPressed: onSwap,
                  tooltip: 'Swap from and to',
                  icon: Icon(
                    Icons.swap_vert_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: toController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'To',
                prefixIcon: Icon(Icons.location_on_rounded),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: onPickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Travel date',
                  prefixIcon: Icon(Icons.calendar_today_rounded),
                ),
                child: Text(
                  tripDateLabel,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: planning ? null : onFindRoutes,
              style: FilledButton.styleFrom(
                backgroundColor: _navyCta,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _navyCta.withValues(alpha: 0.45),
                disabledForegroundColor: Colors.white70,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              icon: planning
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.search_rounded, size: 22),
              label: Text(planning ? 'Finding routes…' : 'Find routes'),
            ),
          ],
        ),
      ),
    );
  }
}
