import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/transport_models.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/emergency_providers.dart';
import '../../../repositories/admin_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common/common_widgets.dart';

class AdminAlertsTab extends ConsumerStatefulWidget {
  const AdminAlertsTab({super.key});

  @override
  ConsumerState<AdminAlertsTab> createState() => _AdminAlertsTabState();
}

class _AdminAlertsTabState extends ConsumerState<AdminAlertsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Color _accent(AlertSeverity s) => switch (s) {
        AlertSeverity.info => const Color(0xFF185FA5),
        AlertSeverity.warning => const Color(0xFFEF9F27),
        AlertSeverity.danger => const Color(0xFFE24B4A),
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final alertsAsync = ref.watch(adminAlertsStreamProvider);
    final panicOn = ref.watch(panicActiveProvider);
    final ts = DateFormat.MMMd().add_jm();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Alerts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppThemeColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => ref.invalidate(adminAlertsStreamProvider),
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppThemeColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppThemeColors.borderLight, width: 0.5),
            ),
            child: Row(
              children: [
                Icon(
                  panicOn
                      ? Icons.warning_amber_rounded
                      : Icons.health_and_safety_outlined,
                  color: panicOn
                      ? AppThemeColors.errorText
                      : AppThemeColors.successText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    panicOn
                        ? 'Panic mode active on this device.'
                        : 'No active panic session on this device.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppThemeColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: alertsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => StatePlaceholder(
              icon: Icons.crisis_alert_outlined,
              title: 'Alerts failed',
              message: e.toString(),
              onRetry: () => ref.invalidate(adminAlertsStreamProvider),
            ),
            data: (alerts) {
              if (alerts.isEmpty) {
                return const Center(
                  child: Text(
                    'No transport alerts from Supabase.',
                    style: TextStyle(color: AppThemeColors.textSecondary),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: alerts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final a = alerts[i];
                  final accent = _accent(a.severity);
                  final acked = a.acknowledgedAt != null;
                  return Container(
                    decoration: BoxDecoration(
                      color: AppThemeColors.bgCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppThemeColors.borderLight,
                        width: 0.5,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 4,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(16),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppThemeColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    a.message,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppThemeColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          a.createdAt != null
                                              ? ts.format(
                                                  a.createdAt!.toLocal(),
                                                )
                                              : '',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppThemeColors.textHint,
                                          ),
                                        ),
                                      ),
                                      if (acked)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppThemeColors.successBg,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'Acknowledged',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppThemeColors.successText,
                                            ),
                                          ),
                                        )
                                      else
                                        TextButton(
                                          onPressed: () async {
                                            await AdminRepository.instance
                                                .acknowledgeAlert(a.id);
                                            ref.invalidate(
                                              adminAlertsStreamProvider,
                                            );
                                          },
                                          child: const Text('Acknowledge'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
