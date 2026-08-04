import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../maps/geocoding_service.dart';
import '../maps/maps_providers.dart';
import '../maps/picked_location.dart';
import '../theme/app_theme.dart';

/// Google Maps-style "drag the map, pin stays centered" picker — avoids managing a separate
/// draggable-marker state, the map's own camera position is the single source of truth for
/// what's picked.
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({
    this.initialLocation,
    this.readOnly = false,
    super.key,
  });

  final LatLng? initialLocation;

  /// View-only mode — no search, no "use my location", no confirm button, just a fully
  /// pannable/zoomable map with a fixed marker at [initialLocation]. Used to let someone actually
  /// look at a confirmed event's location instead of only seeing a small static preview.
  final bool readOnly;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  static const _defaultCenter = LatLng(
    14.5995,
    120.9842,
  ); // Manila — a reasonable default center

  final _mapController = MapController();
  final _searchController = TextEditingController();
  late LatLng _center = widget.initialLocation ?? _defaultCenter;
  List<GeocodingResult> _searchResults = [];
  bool _searching = false;
  bool _searchFailed = false;
  bool _confirming = false;
  bool _locating = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Debounced, not fired on every keystroke — Nominatim's usage policy caps public requests at
  /// 1/second, and typing a place name fires several keystrokes well within that window. Without
  /// this, normal typing speed alone was enough to get every search rejected with a 429, which
  /// then silently looked exactly like "no results found" (see the try/catch below).
  void _onQueryChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _searchResults = [];
        _searchFailed = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () => _search(query));
  }

  Future<void> _search(String query) async {
    setState(() {
      _searching = true;
      _searchFailed = false;
    });
    try {
      final results = await ref
          .read(geocodingServiceProvider)
          .search(
            query,
            biasLatitude: _center.latitude,
            biasLongitude: _center.longitude,
          );
      if (!mounted) return;
      setState(() => _searchResults = results);
    } catch (_) {
      if (!mounted) return;
      // Surfaced, not swallowed — an empty _searchResults list looks identical to "genuinely no
      // matches" otherwise, which made a rate-limited/network-failed search indistinguishable
      // from "that place doesn't exist" and impossible to tell apart from the UI alone.
      setState(() {
        _searchResults = [];
        _searchFailed = true;
      });
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _selectResult(GeocodingResult result) {
    final target = LatLng(result.latitude, result.longitude);
    setState(() {
      _center = target;
      _searchResults = [];
      _searchController.text = result.displayName;
    });
    _mapController.move(target, 16);
    FocusScope.of(context).unfocus();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationError('Turn on location services to use this.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationError(
          "Location access is off — enable it in your device settings to use this.",
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (!mounted) return;

      final target = LatLng(position.latitude, position.longitude);
      setState(() {
        _center = target;
        _searchResults = [];
        _searchController.clear();
      });
      _mapController.move(target, 16);
    } catch (_) {
      _showLocationError("Couldn't get your location. Try again.");
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showLocationError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final address = await ref
        .read(geocodingServiceProvider)
        .reverseGeocode(_center.latitude, _center.longitude);
    if (!mounted) return;
    Navigator.of(context).pop(
      PickedLocation(
        latitude: _center.latitude,
        longitude: _center.longitude,
        address: address,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.readOnly ? 'Location' : 'Pick a location'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 15,
              onPositionChanged: widget.readOnly
                  ? null
                  : (camera, hasGesture) {
                      if (hasGesture) _center = camera.center;
                    },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.youg.youg',
              ),
              // Read-only: a real marker anchored to the location, so it stays put as you pan/zoom
              // around it. Picking mode instead uses a screen-centered overlay below (the map's
              // camera center IS the picked point there, so the pin must always stay on-screen-center).
              if (widget.readOnly)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _center,
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.location_pin,
                        size: 44,
                        color: AppColors.busyRed,
                      ),
                    ),
                  ],
                ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          if (!widget.readOnly)
            const IgnorePointer(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(
                    Icons.location_pin,
                    size: 48,
                    color: AppColors.busyRed,
                  ),
                ),
              ),
            ),
          if (!widget.readOnly)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Column(
                children: [
                  Material(
                    elevation: 3,
                    borderRadius: BorderRadius.circular(14),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search for a place',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searching
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: _onQueryChanged,
                    ),
                  ),
                  if (_searchFailed)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: AppColors.busyRed,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              "Couldn't search right now — try again in a moment.",
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_searchResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      constraints: const BoxConstraints(maxHeight: 240),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final result = _searchResults[index];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.place_outlined),
                            title: Text(
                              result.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _selectResult(result),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          if (!widget.readOnly)
            Positioned(
              bottom: 92,
              right: 16,
              child: FloatingActionButton.small(
                heroTag: 'use-current-location',
                onPressed: _locating ? null : _useCurrentLocation,
                backgroundColor: AppColors.surface(context),
                foregroundColor: AppColors.iconPrimary(context),
                child: _locating
                    ? SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.iconPrimary(context),
                        ),
                      )
                    : const Icon(Icons.my_location_rounded),
              ),
            ),
          if (!widget.readOnly)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: FilledButton(
                onPressed: _confirming ? null : _confirm,
                child: _confirming
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onFilledButton(context),
                        ),
                      )
                    : const Text('Use this location'),
              ),
            ),
        ],
      ),
    );
  }
}
