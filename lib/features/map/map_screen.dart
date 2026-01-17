import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../repo/buildings_repo.dart';
import '../../repo/building.dart';
import '../details/building_details_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _repo = BuildingsRepo();
  GoogleMapController? _controller;

  Position? _userPos;
  bool _locLoading = false;

  // York University (Keele campus area)
  static const LatLng _yorkUCenter = LatLng(43.7735, -79.5019);

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    setState(() => _locLoading = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locLoading = false);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _locLoading = false);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userPos = pos;
        _locLoading = false;
      });
    } catch (_) {
      setState(() => _locLoading = false);
    }
  }

  Set<Marker> _buildMarkers(List<Building> buildings) {
    return buildings.map((b) {
      final markerId = MarkerId(b.id.toString());

      return Marker(
        markerId: markerId,
        position: LatLng(b.lat, b.lng),
        infoWindow: InfoWindow(
          title: b.name,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BuildingDetailsScreen(
                  building: b,
                  userPos: _userPos,
                ),
              ),
            );
          },
        ),
        onTap: () {
          // optional: you can also open bottom sheet later
        },
      );
    }).toSet();
  }

  void _moveToUser() {
    final p = _userPos;
    if (p == null || _controller == null) return;

    _controller!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(p.latitude, p.longitude), 17),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialTarget = _userPos == null
        ? _yorkUCenter
        : LatLng(_userPos!.latitude, _userPos!.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map'),
        actions: [
          IconButton(
            onPressed: _getUserLocation,
            icon: _locLoading
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
      body: FutureBuilder<List<Building>>(
        future: _repo.getAllBuildings(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final buildings = snap.data!;
          final markers = _buildMarkers(buildings);

          return GoogleMap(
            initialCameraPosition: CameraPosition(
              target: initialTarget,
              zoom: 15,
            ),
            myLocationEnabled: _userPos != null,
            myLocationButtonEnabled: false,
            markers: markers,
            onMapCreated: (c) => _controller = c,
          );
        },
      ),
      floatingActionButton: _userPos == null
          ? null
          : FloatingActionButton(
        onPressed: _moveToUser,
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
