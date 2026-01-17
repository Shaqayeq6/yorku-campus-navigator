import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';


import 'package:yorku_campus_navigator/repo/buildings_repo.dart';
import 'package:yorku_campus_navigator/features/map/map_screen.dart';

import 'package:yorku_campus_navigator/repo/building.dart';
import 'package:yorku_campus_navigator/features/details/building_details_screen.dart';
import 'package:yorku_campus_navigator/core/navigation/maps_launcher.dart';


enum SortMode { az, nearest }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = BuildingsRepo();
  final _searchCtrl = TextEditingController();

  // Full data from DB
  List<Building> _all = [];

  // Visible data after search/filter/sort
  List<Building> _visible = [];

  // UX state
  SortMode _sortMode = SortMode.az;
  String _query = '';
  Timer? _debounce;

  // For "nearest"
  Position? _userPos;
  bool _locLoading = false;
  String? _locError;

  @override
  void initState() {
    super.initState();
    _loadBuildings();
  }

  Future<void> _loadBuildings() async {
    final data = await _repo.getAllBuildings(); // already works in your project
    setState(() {
      _all = data;
      _applySearchFilterSort();
    });
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      setState(() {
        _query = value.trim();
        _applySearchFilterSort();
      });
    });
  }

  Future<void> _enableNearestMode() async {
    setState(() {
      _sortMode = SortMode.nearest;
      _locLoading = true;
      _locError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are off. Turn them on to sort by nearest.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permission permanently denied (enable it in Settings).');
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userPos = pos;
        _locLoading = false;
        _applySearchFilterSort();
      });
    } catch (e) {
      setState(() {
        _locLoading = false;
        _locError = e.toString();
        // fall back to A-Z if nearest fails
        _sortMode = SortMode.az;
        _applySearchFilterSort();
      });
    }
  }

  void _setAZMode() {
    setState(() {
      _sortMode = SortMode.az;
      _applySearchFilterSort();
    });
  }

  void _applySearchFilterSort() {
    // 1) Search filter
    final q = _query.toLowerCase();
    var list = _all.where((b) {
      final name = (b.name).toLowerCase();
      final code = (b.code ?? '').toLowerCase();
      if (q.isEmpty) return true;
      return name.contains(q) || code.contains(q);
    }).toList();

    // 2) Sort
    if (_sortMode == SortMode.az) {
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else {
      // Nearest: only if we have user position AND building coords
      final pos = _userPos;
      if (pos != null) {
        list.sort((a, b) {
          final da = _distanceMeters(pos, a);
          final db = _distanceMeters(pos, b);
          return da.compareTo(db);
        });
      } else {
        // fallback
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      }
    }

    _visible = list;
  }

  double _distanceMeters(Position pos, Building b) {
    // If your Building has lat/lng nullable, treat missing coords as "far away"
    final lat = b.lat;
    final lng = b.lng;
    if (lat == null || lng == null) return double.infinity;

    return _haversineMeters(pos.latitude, pos.longitude, lat, lng);
  }

  double _haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0; // Earth radius meters
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) *
            sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  double _deg2rad(double d) => d * pi / 180.0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showNearestInfo = _sortMode == SortMode.nearest;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Navigation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MapScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Where do you want to go? (e.g., Vari Hall / VH)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {
                      _query = '';
                      _applySearchFilterSort();
                    });
                  },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),

          // Filter / sort chips (navigation style)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('A–Z'),
                  selected: _sortMode == SortMode.az,
                  onSelected: (_) => _setAZMode(),
                ),
                ChoiceChip(
                  label: _locLoading ? const Text('Nearest…') : const Text('Nearest'),
                  selected: _sortMode == SortMode.nearest,
                  onSelected: (_) => _enableNearestMode(),
                ),
                // Later we can add: "Favorites", "Open now", "Accessible", etc.
              ],
            ),
          ),

          if (showNearestInfo && _locError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Text(
                _locError!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),

          const SizedBox(height: 8),

          // Results
          Expanded(
            child: _visible.isEmpty
                ? const Center(child: Text('No matches. Try another building name/code.'))
                : ListView.separated(
              itemCount: _visible.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final b = _visible[i];

                // distance label if nearest and available
                String? distanceLabel;
                if (_sortMode == SortMode.nearest && _userPos != null) {
                  final d = _distanceMeters(_userPos!, b);
                  if (d.isFinite) {
                    distanceLabel = d >= 1000
                        ? '${(d / 1000).toStringAsFixed(1)} km away'
                        : '${d.toStringAsFixed(0)} m away';
                  }
                }

                return ListTile(
                  leading: const Icon(Icons.location_city),
                  title: Text(b.name),
                  subtitle: Text([
                    if ((b.code ?? '').isNotEmpty) 'Code: ${b.code}',
                    if (distanceLabel != null) distanceLabel,
                  ].join(' • ')),
                  trailing: FilledButton.tonal(
                    onPressed: () async {
                      if (_userPos == null) {
                        await _enableNearestMode(); // fetch location if not available
                      }
                      if (_userPos == null) return;

                      await MapsLauncher.openDirections(
                        fromLat: _userPos!.latitude,
                        fromLng: _userPos!.longitude,
                        to: b,
                      );
                    },
                    child: const Text('Navigate'),
                  ),
                  onTap: () async {
                    if (_userPos == null) {
                      await _enableNearestMode(); // fetch location + permission
                    }

                    if (!context.mounted) return;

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

                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
