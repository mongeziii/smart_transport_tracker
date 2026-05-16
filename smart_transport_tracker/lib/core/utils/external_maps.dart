import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Google Maps `travelmode` query values for the dir URL.
enum MapsTravelMode {
  driving,
  transit,
  walking,
}

String _travelModeQuery(MapsTravelMode mode) => switch (mode) {
      MapsTravelMode.driving => 'driving',
      MapsTravelMode.transit => 'transit',
      MapsTravelMode.walking => 'walking',
    };

/// Opens Google Maps with directions to [lat], [lng] using [mode].
Future<void> openDirections(
  double lat,
  double lng, {
  MapsTravelMode mode = MapsTravelMode.driving,
}) async {
  final uri = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$lat,$lng',
    'travelmode': _travelModeQuery(mode),
  });

  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Bottom sheet: driving, transit, or walking, then opens Google Maps.
Future<void> showMapsDirectionsPicker(
  BuildContext context,
  double lat,
  double lng,
) async {
  final theme = Theme.of(context);
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              'Open in Google Maps',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.directions_car_rounded),
            title: const Text('Driving'),
            onTap: () {
              Navigator.pop(sheetContext);
              openDirections(lat, lng, mode: MapsTravelMode.driving);
            },
          ),
          ListTile(
            leading: const Icon(Icons.train_rounded),
            title: const Text('Transit'),
            onTap: () {
              Navigator.pop(sheetContext);
              openDirections(lat, lng, mode: MapsTravelMode.transit);
            },
          ),
          ListTile(
            leading: const Icon(Icons.directions_walk_rounded),
            title: const Text('Walking'),
            onTap: () {
              Navigator.pop(sheetContext);
              openDirections(lat, lng, mode: MapsTravelMode.walking);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
