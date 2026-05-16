import 'package:flutter/material.dart';

import '../config/env_config.dart';

/// Shown when `ENABLE_DEMO_MODE=true` in `.env` (live backend not connected).
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!EnvConfig.demoMode) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: const Color(0xFFE6F1FB),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Color(0xFF185FA5),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demo mode — live data not connected',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF185FA5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
