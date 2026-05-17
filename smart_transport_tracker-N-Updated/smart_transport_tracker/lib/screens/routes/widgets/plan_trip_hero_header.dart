import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Dark branded hero strip for the trip planner (Material 3).
class PlanTripHeroHeader extends StatelessWidget {
  const PlanTripHeroHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.favoriteAction,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? favoriteAction;

  static const double preferredHeight = 152;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: preferredHeight,
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppThemeColors.navyHero),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (onBack != null)
                      IconButton(
                        onPressed: onBack,
                        tooltip: 'Back',
                        style: IconButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.95),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const SizedBox(width: 8),
                    const Spacer(),
                    if (favoriteAction != null) favoriteAction!,
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  letterSpacing: -0.3,
                                ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                                height: 1.35,
                              ),
                        ),
                      ],
                    ],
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

/// Star / favorite control styled for the hero (light icon on dark).
class PlanTripFavoriteButton extends StatelessWidget {
  const PlanTripFavoriteButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onPressed,
        tooltip: 'Save favorite',
        icon: const Icon(Icons.star_rounded),
        color: AppThemeColors.accentGreen,
      ),
    );
  }
}
