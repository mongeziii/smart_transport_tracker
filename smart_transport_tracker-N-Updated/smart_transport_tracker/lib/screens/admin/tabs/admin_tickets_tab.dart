import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/transport_models.dart';
import '../../../providers/admin_providers.dart';
import '../../../repositories/admin_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common/common_widgets.dart';

class AdminTicketsTab extends ConsumerStatefulWidget {
  const AdminTicketsTab({super.key});

  @override
  ConsumerState<AdminTicketsTab> createState() => _AdminTicketsTabState();
}

class _AdminTicketsTabState extends ConsumerState<AdminTicketsTab>
    with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();
  TicketStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  List<AdminTicketRow> _applyFilters(List<AdminTicketRow> raw) {
    var list = raw;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (r) =>
                r.ticket.userId.toLowerCase().contains(q) ||
                r.userDisplay.toLowerCase().contains(q) ||
                r.ticket.routeName.toLowerCase().contains(q) ||
                r.ticket.bookingReference.toLowerCase().contains(q),
          )
          .toList();
    }
    if (_status != null) {
      list = list.where((r) => r.ticket.status == _status).toList();
    }
    return list;
  }

  ({int count, double revenue}) _monthStats(List<AdminTicketRow> all) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final month = all.where((r) {
      final p = r.ticket.purchasedAt;
      return p != null && !p.isBefore(start);
    });
    final revenue = month.fold<double>(0, (a, r) => a + r.ticket.fare);
    return (count: month.length, revenue: revenue);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ticketsAsync = ref.watch(adminTicketsStreamProvider);
    final theme = Theme.of(context);
    final dateFmt = DateFormat.MMMd().add_jm();

    return ticketsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => StatePlaceholder(
        icon: Icons.receipt_long_outlined,
        title: 'Tickets unavailable',
        message: e.toString(),
        onRetry: () => ref.invalidate(adminTicketsStreamProvider),
      ),
      data: (all) {
        final filtered = _applyFilters(all);
        final month = _monthStats(all);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tickets',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppThemeColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: () =>
                        ref.invalidate(adminTicketsStreamProvider),
                    icon: const Icon(Icons.sync_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Tickets this month',
                      value: '${month.count}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Revenue this month',
                      value: 'R${month.revenue.toStringAsFixed(0)}',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _status == null,
                    onSelected: (_) => setState(() => _status = null),
                  ),
                  for (final s in TicketStatus.values)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search route, email, booking ref…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        all.isEmpty
                            ? 'No tickets returned (check admin RLS / sign in fresh).'
                            : 'No tickets match filters.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppThemeColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final row = filtered[i];
                        final t = row.ticket;
                        return Container(
                          decoration: BoxDecoration(
                            color: AppThemeColors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppThemeColors.borderLight,
                              width: 0.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      t.routeName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppThemeColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'R${t.fare.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppThemeColors.navyPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                row.userDisplay,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppThemeColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${t.status.label} · ${t.transportType} · ${t.paymentMethod}'
                                '${t.purchasedAt != null ? ' · ${dateFmt.format(t.purchasedAt!.toLocal())}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppThemeColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppThemeColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w500,
              color: AppThemeColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppThemeColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
