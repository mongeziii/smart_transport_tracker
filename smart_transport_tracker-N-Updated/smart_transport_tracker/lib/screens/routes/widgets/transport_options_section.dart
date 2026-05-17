import 'package:flutter/material.dart';

/// Premium transport mode selector (icon + label, selected state).
class TransportOptionsSection extends StatelessWidget {
  const TransportOptionsSection({
    super.key,
    required this.selectedType,
    required this.onSelect,
  });

  final String selectedType;
  final ValueChanged<String> onSelect;

  static const List<({String id, String label, IconData icon})> _options = [
    (id: 'taxi', label: 'Taxi', icon: Icons.local_taxi_rounded),
    (id: 'minibus', label: 'Minibus', icon: Icons.airport_shuttle_rounded),
    (id: 'bus', label: 'Bus', icon: Icons.directions_bus_rounded),
    (id: 'rapid', label: 'Rapid', icon: Icons.train_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            'Best transport options',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth > 420;
            if (wide) {
              return Row(
                children: [
                  for (var i = 0; i < _options.length; i++) ...[
                    Expanded(
                      child: _TransportOptionTile(
                        label: _options[i].label,
                        icon: _options[i].icon,
                        selected: selectedType == _options[i].id,
                        onTap: () => onSelect(_options[i].id),
                      ),
                    ),
                    if (i < _options.length - 1) const SizedBox(width: 10),
                  ],
                ],
              );
            }
            return SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _options.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final o = _options[i];
                  return SizedBox(
                    width: 100,
                    child: _TransportOptionTile(
                      label: o.label,
                      icon: o.icon,
                      selected: selectedType == o.id,
                      onTap: () => onSelect(o.id),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TransportOptionTile extends StatelessWidget {
  const _TransportOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: selected
          ? scheme.primary.withValues(alpha: 0.14)
          : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
