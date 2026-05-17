import 'dart:io';

import 'package:csv/csv.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../models/transport_models.dart';
import '../../../models/vehicle.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/data_providers.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common/common_widgets.dart';

class AdminReportsTab extends ConsumerStatefulWidget {
  const AdminReportsTab({super.key});

  @override
  ConsumerState<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends ConsumerState<AdminReportsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _exportCsv(List<Ticket> tickets) async {
    final rows = <List<String>>[
      [
        'id',
        'user_id',
        'route',
        'fare',
        'status',
        'purchased_at',
        'payment',
      ],
      ...tickets.map(
        (t) => [
          t.id,
          t.userId,
          t.routeName,
          t.fare.toString(),
          t.status.name,
          t.purchasedAt?.toIso8601String() ?? '',
          t.paymentMethod,
        ],
      ),
    ];
    final csv = const ListToCsvConverter().convert(rows);
    if (kIsWeb) {
      await Share.share(csv, subject: 'Tickets export');
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/tickets_export.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles([XFile(file.path)], text: 'Tickets CSV');
  }

  Future<void> _exportPdf(List<Ticket> tickets) async {
    final doc = pw.Document();
    final slice = tickets.take(40).toList();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Smart Transport — ticket snapshot',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Route',
                'Fare',
                'Status',
                'Purchased',
              ],
              data: slice
                  .map(
                    (t) => [
                      t.routeName,
                      'R${t.fare.toStringAsFixed(2)}',
                      t.status.label,
                      t.purchasedAt != null
                          ? DateFormat.MMMd().format(t.purchasedAt!.toLocal())
                          : '',
                    ],
                  )
                  .toList(),
            ),
            if (tickets.length > slice.length)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 8),
                child: pw.Text(
                  '… and ${tickets.length - slice.length} more rows (see CSV).',
                ),
              ),
          ],
        ),
      ),
    );
    final bytes = await doc.save();
    if (kIsWeb) {
      await Share.share(
        'PDF export (${bytes.length} bytes) — use mobile/desktop for file share.',
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/tickets_export.pdf');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: 'Tickets PDF');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ticketsAsync = ref.watch(adminTicketsStreamProvider);
    final vehiclesAsync = ref.watch(vehiclesStreamProvider);
    final alertsAsync = ref.watch(adminAlertsStreamProvider);
    final theme = Theme.of(context);
    const chartPrimary = AppThemeColors.navyPrimary;
    const chartSecondary = Color(0xFF1D9E75);
    const gridColor = AppThemeColors.borderLight;

    return ticketsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => StatePlaceholder(
        icon: Icons.insights_outlined,
        title: 'Reports unavailable',
        message: e.toString(),
        onRetry: () => ref.invalidate(adminTicketsStreamProvider),
      ),
      data: (ticketRows) {
        final tickets = ticketRows.map((r) => r.ticket).toList();
        final vehicles = vehiclesAsync.valueOrNull ?? const <Vehicle>[];
        final alerts = alertsAsync.valueOrNull ?? const <TransportAlert>[];

        final routeCounts = <String, int>{};
        for (final t in tickets) {
          final k = t.routeName.isEmpty ? 'Unknown' : t.routeName;
          routeCounts[k] = (routeCounts[k] ?? 0) + 1;
        }
        final topRoutes = routeCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final chartRoutes = topRoutes.take(8).toList();

        final active = vehicles.where((v) => v.status == VehicleStatus.active).length;
        final idle = vehicles.where((v) => v.status == VehicleStatus.idle).length;
        final offline =
            vehicles.where((v) => v.status == VehicleStatus.offline).length;

        final sevCounts = <AlertSeverity, int>{
          AlertSeverity.info: 0,
          AlertSeverity.warning: 0,
          AlertSeverity.danger: 0,
        };
        for (final a in alerts) {
          sevCounts[a.severity] = (sevCounts[a.severity] ?? 0) + 1;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Reports',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: ticketRows.isEmpty
                      ? null
                      : () => _exportCsv(tickets),
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('CSV'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: ticketRows.isEmpty
                      ? null
                      : () => _exportPdf(tickets),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Ticket volume by route (top ${chartRoutes.length})',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            PremiumCard(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
              radius: 16,
              child: SizedBox(
                height: 200,
                child: chartRoutes.isEmpty
                    ? const Center(child: Text('No ticket data'))
                    : BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: gridColor,
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            topTitles: const AxisTitles(),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                getTitlesWidget: (value, _) {
                                  final i = value.toInt();
                                  if (i < 0 || i >= chartRoutes.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final label = chartRoutes[i].key;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      label.length > 6
                                          ? '${label.substring(0, 6)}…'
                                          : label,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: theme
                                            .colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(chartRoutes.length, (i) {
                            final h = chartRoutes[i].value.toDouble();
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: h,
                                  width: 14,
                                  borderRadius: BorderRadius.circular(6),
                                  color: chartPrimary,
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Fleet status',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: Row(
                children: [
                  Expanded(
                    child: PremiumCard(
                      padding: const EdgeInsets.all(12),
                      radius: 16,
                      child: active + idle + offline == 0
                          ? const Center(child: Text('No vehicles'))
                          : PieChart(
                              PieChartData(
                                sections: [
                                  if (active > 0)
                                    PieChartSectionData(
                                      value: active.toDouble(),
                                      title: 'Act\n$active',
                                      color: chartSecondary,
                                      radius: 52,
                                    ),
                                  if (idle > 0)
                                    PieChartSectionData(
                                      value: idle.toDouble(),
                                      title: 'Idle\n$idle',
                                      color: AppColors.warning,
                                      radius: 48,
                                    ),
                                  if (offline > 0)
                                    PieChartSectionData(
                                      value: offline.toDouble(),
                                      title: 'Off\n$offline',
                                      color: AppColors.danger,
                                      radius: 44,
                                    ),
                                ],
                                sectionsSpace: 2,
                                centerSpaceRadius: 28,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PremiumCard(
                      padding: const EdgeInsets.all(12),
                      radius: 16,
                      child: Builder(
                        builder: (context) {
                          final i = sevCounts[AlertSeverity.info]!;
                          final w = sevCounts[AlertSeverity.warning]!;
                          final d = sevCounts[AlertSeverity.danger]!;
                          if (i + w + d == 0) {
                            return const Center(child: Text('No alerts'));
                          }
                          return PieChart(
                            PieChartData(
                              sections: [
                                if (i > 0)
                                  PieChartSectionData(
                                    value: i.toDouble(),
                                    title: 'Info',
                                    color: AppColors.info,
                                    radius: 50,
                                  ),
                                if (w > 0)
                                  PieChartSectionData(
                                    value: w.toDouble(),
                                    title: 'Warn',
                                    color: AppColors.warning,
                                    radius: 46,
                                  ),
                                if (d > 0)
                                  PieChartSectionData(
                                    value: d.toDouble(),
                                    title: 'Danger',
                                    color: AppColors.danger,
                                    radius: 42,
                                  ),
                              ],
                              sectionsSpace: 2,
                              centerSpaceRadius: 24,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Left: vehicles · Right: alert severities (loaded window)',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}
