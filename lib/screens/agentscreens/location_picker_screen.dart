import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialPosition;
  const LocationPickerScreen({super.key, this.initialPosition});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  LatLng? _lastMapPosition;
  LatLng? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialPosition;
    _lastMapPosition = widget.initialPosition;
  }

  void _onCameraMove(CameraPosition position) {
    _lastMapPosition = position.target;
  }

  void _onCameraIdle() {
    // Commit the last map center as the selected position when camera stops moving
    if (_lastMapPosition != null) {
      setState(() {
        _selected = _lastMapPosition;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final LatLng defaultCenter =
        widget.initialPosition ?? const LatLng(33.6844, 73.0479); // Islamabad

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          TextButton(
            onPressed: _selected == null
                ? null
                : () => Navigator.pop(context, _selected),
            child: const Text('DONE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition:
                CameraPosition(target: defaultCenter, zoom: 16),
            onMapCreated: (_) {},
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            onCameraMove: _onCameraMove,
            onCameraIdle: _onCameraIdle,
            // Keep markers empty; selection is by center pointer
          ),

          // Polished center pointer with 'parkpal' label
          Center(
            child: IgnorePointer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gradient pill with blur backdrop
                  ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withOpacity(0.9),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 10,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white24,
                              ),
                              child: const Icon(Icons.local_parking,
                                  size: 18, color: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'parkpal',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Main pointer icon
                  Icon(
                    Icons.place,
                    size: 56,
                    color: Theme.of(context).colorScheme.secondary,
                    shadows: const [
                      Shadow(
                          blurRadius: 8,
                          color: Colors.black26,
                          offset: Offset(0, 4)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Small white center dot
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: const Offset(0, 4))
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom preview + confirm
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Card(
                  color: Colors.white70,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        const Icon(Icons.my_location),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selected != null
                                ? 'Lat: ${_selected!.latitude.toStringAsFixed(6)}, Lng: ${_selected!.longitude.toStringAsFixed(6)}'
                                : 'Move the map to pick a location',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _selected == null
                              ? null
                              : () => Navigator.pop(context, _selected),
                          child: const Text('Confirm'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
