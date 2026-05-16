import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../services/local_storage_service.dart';
import '../../services/offline_sync_service.dart';
import '../../widgets/common/common_widgets.dart';

/// Inspect pending offline Supabase writes (same queue as [OfflineSyncService]).
class OfflineQueueScreen extends ConsumerStatefulWidget {
  const OfflineQueueScreen({super.key});

  @override
  ConsumerState<OfflineQueueScreen> createState() => _OfflineQueueScreenState();
}

class _OfflineQueueScreenState extends ConsumerState<OfflineQueueScreen> {
  List<Map<String, dynamic>> _read() {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyOfflineSyncQueue);
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear queue?'),
        content: const Text(
          'Removes pending offline items from this device. '
          'They will not sync unless recreated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await LocalStorageService.instance.write(
      AppConstants.boxSettings,
      AppConstants.keyOfflineSyncQueue,
      <Map<String, dynamic>>[],
    );
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline queue cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _read();
    const encoder = JsonEncoder.withIndent('  ');
    final pretty = items.isEmpty
        ? 'Queue is empty.'
        : items.map((e) => encoder.convert(e)).join('\n\n');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline sync queue'),
        actions: [
          IconButton(
            tooltip: 'Flush to server',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await OfflineSyncService.instance.flush();
              if (!mounted) return;
              setState(() {});
              messenger.showSnackBar(
                const SnackBar(content: Text('Flush attempted')),
              );
            },
            icon: const Icon(Icons.cloud_upload_rounded),
          ),
          IconButton(
            tooltip: 'Clear queue',
            onPressed: items.isEmpty ? null : _clear,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${items.length} pending item(s)',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          PremiumCard(
            padding: const EdgeInsets.all(12),
            radius: 16,
            child: SelectableText(
              pretty,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
