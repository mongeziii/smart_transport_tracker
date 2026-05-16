import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Custom bottom bar: active tab is a 44×44 navy rounded square with a white
/// icon; inactive tabs show icon + small label. Preserves indices 0–3 for the
/// main shell ([Home], [Live], [Tickets], [Alerts]).
class PremiumBottomNav extends StatelessWidget {
  const PremiumBottomNav({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _items = <_NavSpec>[
    _NavSpec(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavSpec(Icons.map_outlined, Icons.map_rounded, 'Live'),
    _NavSpec(
      Icons.confirmation_number_outlined,
      Icons.confirmation_number_rounded,
      'Tickets',
    ),
    _NavSpec(
      Icons.notifications_outlined,
      Icons.notifications_rounded,
      'Alerts',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inactive = theme.colorScheme.onSurfaceVariant;
    final topBorder =
        isDark ? AppThemeColors.darkBorder : AppThemeColors.borderLight;
    final barBg = isDark ? AppThemeColors.darkCard : AppThemeColors.bgCard;

    return Material(
      color: barBg,
      child: Container(
        decoration: BoxDecoration(
          color: barBg,
          border: Border(
            top: BorderSide(color: topBorder, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 65,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: '${_items[i].label} tab${i == currentIndex ? ', selected' : ''}',
                        selected: i == currentIndex,
                        child: _NavSlot(
                          spec: _items[i],
                          selected: i == currentIndex,
                          inactiveColor: inactive,
                          onTap: () => onDestinationSelected(i),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSpec {
  const _NavSpec(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.spec,
    required this.selected,
    required this.inactiveColor,
    required this.onTap,
  });

  final _NavSpec spec;
  final bool selected;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      splashColor: AppThemeColors.navyPrimary.withValues(alpha: 0.12),
      child: SizedBox(
        height: 65,
        child: Center(
          child: selected
              ? Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AppThemeColors.navyPrimary,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: Theme.of(context).brightness == Brightness.dark
                        ? null
                        : [
                            BoxShadow(
                              color: AppThemeColors.navyPrimary
                                  .withValues(alpha: 0.22),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(spec.selectedIcon, color: Colors.white, size: 24),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(spec.icon, color: inactiveColor, size: 22),
                    const SizedBox(height: 2),
                    Text(
                      spec.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: inactiveColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
