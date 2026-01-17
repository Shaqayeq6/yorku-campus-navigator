import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../repo/building.dart';
import '../../core/navigation/maps_launcher.dart';
import 'package:url_launcher/url_launcher.dart';

class BuildingDetailsScreen extends StatelessWidget {
  final Building building;
  final Position? userPos;

  const BuildingDetailsScreen({
    super.key,
    required this.building,
    required this.userPos,
  });

  @override
  Widget build(BuildContext context) {
    final code = (building.code ?? '').trim();
    final desc = (building.description ?? '').trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Building Details'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              building.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),

            if (code.isNotEmpty)
              Text(
                'OSM ID: $code',
                style: Theme.of(context).textTheme.bodyMedium,
              ),

            const SizedBox(height: 12),

            if (desc.isNotEmpty)
              Text(
                desc,
                style: Theme.of(context).textTheme.bodyLarge,
              ),

            const SizedBox(height: 16),

            Text(
              'Coordinates: ${building.lat.toStringAsFixed(6)}, ${building.lng.toStringAsFixed(6)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.directions_walk),
                label: const Text('Navigate'),
                onPressed: userPos == null
                    ? null
                    : () async {
                  await MapsLauncher.openDirections(
                    fromLat: userPos!.latitude,
                    fromLng: userPos!.longitude,
                    to: building,
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.map_outlined),
                label: const Text('Open destination in Maps'),
                onPressed: () async {
                  final uri = Uri.parse(
                    'https://www.google.com/maps/search/?api=1&query=${building.lat},${building.lng}',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
