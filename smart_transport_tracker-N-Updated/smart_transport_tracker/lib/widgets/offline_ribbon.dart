import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/connectivity_providers.dart';

/// Amber top banner when the device has no network connection.
class OfflineRibbon extends ConsumerWidget {
  const OfflineRibbon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(connectivityProvider).isOffline;

    return ClipRect(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: isOffline ? 38 : 0,
        child: isOffline
            ? Container(
              decoration: const BoxDecoration(
                color: Color(0xFFFAEEDA),
                border: Border(
                  bottom: BorderSide(
                    color: Color(0xFFEF9F27),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Row(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 16,
                    color: Color(0xFF854F0B),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline — showing cached data',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF854F0B),
                      ),
                    ),
                  ),
                ],
              ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
