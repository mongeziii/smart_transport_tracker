import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/data_providers.dart';
import '../../providers/voice_intent_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/commuter_fixtures.dart';

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key});

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  final ScrollController _listController = ScrollController();

  /// Approximate row height (card + separator) for scroll-to-index.
  static const double _rowStride = 128;

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tickets = ref.watch(userTicketsProvider);

    ref.listen<int>(ticketsScrollSignalProvider, (prev, next) {
      if (prev == null || next == prev) return;
      tickets.whenData((list) {
        if (list.isEmpty || !_listController.hasClients) return;
        final idx =
            list.indexWhere((t) => t.status == TicketStatus.active);
        final i = idx >= 0 ? idx : 0;
        const headerPad = 96.0;
        final offset = headerPad + _rowStride * i;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_listController.hasClients) return;
          _listController.animateTo(
            offset.clamp(0.0, _listController.position.maxScrollExtent),
            duration: const Duration(milliseconds: 480),
            curve: Curves.easeOutCubic,
          );
        });
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('My tickets'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(userTicketsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: tickets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.error_outline,
          title: 'Could not load tickets',
          message: e.toString(),
          onRetry: () => ref.invalidate(userTicketsProvider),
        ),
        data: (List<Ticket> list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StatePlaceholder(
                      icon: Icons.confirmation_number_outlined,
                      title: 'No tickets yet',
                      message:
                          'Plan a trip to buy your first ticket — bookings work offline with your reference number.',
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/home/planner'),
                      icon: const Icon(Icons.alt_route_rounded),
                      label: const Text('Plan a trip'),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            color: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surface,
            displacement: 40,
            strokeWidth: 2.5,
            onRefresh: () async {
              ref.invalidate(userTicketsProvider);
              await Future.delayed(const Duration(milliseconds: 400));
            },
            child: ListView.builder(
              controller: _listController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: list.length + 2,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: DemoWalletStrip(),
                  );
                }
                if (i == list.length + 1) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 8, bottom: 16),
                    child: LastSyncFooter(),
                  );
                }
                final t = list[i - 1];
                final color = switch (t.status) {
                  TicketStatus.active => AppColors.success,
                  TicketStatus.used => AppColors.info,
                  TicketStatus.expired => AppColors.danger,
                  TicketStatus.cancelled => AppColors.warning,
                };
                return Padding(
                  padding: EdgeInsets.only(bottom: i == list.length ? 4 : 10),
                  child: Card(
                    child: InkWell(
                      onTap: () => context.push(
                            '/home/booking-confirmation',
                            extra: t,
                          ),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              height: 52,
                              width: 52,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.confirmation_number_rounded,
                                color: color,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.routeName,
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${t.origin ?? '—'} → ${t.destination ?? '—'}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme
                                          .colorScheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      StatusBadge(
                                        label: t.status.name.toUpperCase(),
                                        color: color,
                                      ),
                                      if (t.purchasedAt != null) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          Formatters.relativeTime(
                                              t.purchasedAt!),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme.colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              Formatters.currency(t.fare),
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
