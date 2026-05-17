import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/emergency_contact.dart';
import '../providers/app_providers.dart';
import '../providers/data_providers.dart';
import '../services/emergency_service.dart';
import '../services/location_service.dart';

Future<void> showSosBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _SosSheetBody(),
  );
}

IconData _serviceIcon(String key) {
  return switch (key) {
    'police' => Icons.local_police_outlined,
    'ambulance' => Icons.medical_services_outlined,
    'hospital' => Icons.emergency_outlined,
    'fire' => Icons.local_fire_department_outlined,
    'city' => Icons.location_city_outlined,
    _ => Icons.emergency_share_outlined,
  };
}

class _SosSheetBody extends ConsumerWidget {
  const _SosSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final hasPersonal = settings.emergencyContactPhone.trim().isNotEmpty;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                color: const Color(0xFFB71C1C),
                child: Column(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Colors.white, size: 44),
                    const SizedBox(height: 8),
                    Text(
                      'SOS — Who do you need?',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.05,
                      children: EmergencyService.defaultServices
                          .map((c) => _ServiceCard(contact: c))
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'Personal contact',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _PersonalContactCard(
                      hasPersonal: hasPersonal,
                      name: settings.emergencyContactName,
                      phone: settings.emergencyContactPhone,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6A1010),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          if (!hasPersonal) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Add a personal emergency contact first.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          final granted = await LocationService.instance
                              .requestPermission();
                          if (!granted) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Location permission is required for live sharing.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          EmergencyService.instance.startPanicMode(
                            contactPhone:
                                settings.emergencyContactPhone.trim(),
                            locationStream:
                                LocationService.instance.watchPosition(),
                            onTick: () {},
                            sendImmediateLocationSms: true,
                          );
                          if (context.mounted) {
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Live location SMS every 2 min — open Alerts and tap Stop to end.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.share_location_rounded),
                        label: const Text('Start live location sharing (2 min)'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB71C1C),
                          side: const BorderSide(
                              color: Color(0xFFB71C1C), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () async {
                          if (!hasPersonal) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Add a personal emergency contact first.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          final loc = await ref.read(
                            currentLocationProvider.future,
                          );
                          if (!context.mounted) return;
                          await EmergencyService.instance.sendLocationSMS(
                            phone: settings.emergencyContactPhone,
                            lat: loc.latitude,
                            lng: loc.longitude,
                          );
                        },
                        icon: const Icon(Icons.sms_outlined),
                        label: const Text('Send my location via SMS'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.contact});

  final EmergencyContact contact;

  @override
  Widget build(BuildContext context) {
    final label = contact.displayPhone ?? contact.phone;
    return Material(
      color: const Color(0xFFC62828),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final go = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('Call ${contact.name}?'),
              content: Text('Dial ${contact.displayPhone ?? contact.phone}?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Call'),
                ),
              ],
            ),
          );
          if (go == true && context.mounted) {
            await EmergencyService.instance.callNumber(contact.dialPhone);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _serviceIcon(contact.icon),
                color: Colors.white,
                size: 36,
              ),
              const SizedBox(height: 8),
              Text(
                contact.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonalContactCard extends ConsumerWidget {
  const _PersonalContactCard({
    required this.hasPersonal,
    required this.name,
    required this.phone,
  });

  final bool hasPersonal;
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: const Color(0xFF6A1010),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          if (!hasPersonal) {
            if (context.mounted) {
              Navigator.of(context).pop();
              context.push('/home/profile');
            }
            return;
          }
          await EmergencyService.instance.callNumber(phone);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.favorite_outline, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: hasPersonal
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? 'My contact' : name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            phone,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'Add emergency contact',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
              Icon(
                hasPersonal ? Icons.phone_forwarded : Icons.add_circle_outline,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
