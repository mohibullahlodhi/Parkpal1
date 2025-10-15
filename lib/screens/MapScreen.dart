import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _controller;
  LatLng _currentPosition =
      const LatLng(34.1688, 73.2215); // Abbottabad, Pakistan
  bool _locationPermissionGranted = false;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  bool _showSuggestions = false;
  List<String> _suggestions = [];

  // Polyline and directions management
  Set<Polyline> _polylines = {};
  List<LatLng> _routePoints = [];
  static const String _googleApiKey =
      "YOUR_GOOGLE_API_KEY"; // Replace with your actual API key

  final List<String> _popularLocations = [
    "Islamabad, Pakistan",
    "Lahore, Pakistan",
    "Karachi, Pakistan",
    "Abbottabad, Pakistan",
    "Peshawar, Pakistan",
    "Multan, Pakistan",
    "Faisalabad, Pakistan",
    "Rawalpindi, Pakistan",
  ];

  List<Map<String, dynamic>> _nearbySpots = [];

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _fetchNearbySpots();

    // Optionally, you can refresh every 10 seconds like home screen:
    // Timer.periodic(Duration(seconds: 10), (timer) => _fetchNearbySpots());
  }

  Future<void> _fetchNearbySpots() async {
    final spotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingSpots').get();
    final lotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingLots').get();

    List<Map<String, dynamic>> spots =
        spotsSnapshot.docs.map((doc) => doc.data()).toList();
    List<Map<String, dynamic>> lots =
        lotsSnapshot.docs.map((doc) => doc.data()).toList();

    // Merge lot info into each spot
    for (var spot in spots) {
      final spotName = spot['spotName'] ?? '';
      final lot = lots.firstWhere(
        (l) =>
            (l['name'] ?? '').toString().toLowerCase() ==
            spotName.toString().toLowerCase(),
        orElse: () => {},
      );
      spot['total_spaces'] = lot['total_spaces'];
      spot['filled_spaces'] = lot['filled_spaces'];
      spot['empty_spaces'] = lot['empty_spaces'];
    }

    setState(() {
      _nearbySpots = spots;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _showSuggestions = false;
        _suggestions = [];
      } else {
        _showSuggestions = true;
        _suggestions = _popularLocations
            .where((location) =>
                location.toLowerCase().contains(query.toLowerCase()))
            .take(5)
            .toList();
      }
    });
  }

  void _selectSuggestion(String suggestion) {
    _searchController.text = suggestion;
    setState(() {
      _showSuggestions = false;
    });
    _searchLocation(suggestion);
  }

  // Clear existing polylines
  void _clearPolylines() {
    setState(() {
      _polylines.clear();
      _routePoints.clear();
    });
  }

  // Decode polyline string to list of LatLng points
  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }

  // Fetch directions from Google Directions API
  Future<void> _getDirections(LatLng origin, LatLng destination) async {
    final String url = 'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origin.latitude},${origin.longitude}&'
        'destination=${destination.latitude},${destination.longitude}&'
        'key=$_googleApiKey';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final polylinePoints = route['overview_polyline']['points'];
          final List<LatLng> routeCoords = _decodePolyline(polylinePoints);

          setState(() {
            _routePoints = routeCoords;
            _polylines = {
              Polyline(
                polylineId: const PolylineId('route'),
                points: routeCoords,
                color: Colors.blue,
                width: 4,
                patterns: [PatternItem.dash(20), PatternItem.gap(10)],
              ),
            };
          });

          // Adjust camera to show the entire route
          _fitRouteToCamera(origin, destination);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error getting directions: ${e.toString()}'),
            backgroundColor: Colors.red.withOpacity(0.8),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  // Fit the camera to show the entire route
  void _fitRouteToCamera(LatLng origin, LatLng destination) {
    double minLat = origin.latitude < destination.latitude
        ? origin.latitude
        : destination.latitude;
    double maxLat = origin.latitude > destination.latitude
        ? origin.latitude
        : destination.latitude;
    double minLng = origin.longitude < destination.longitude
        ? origin.longitude
        : destination.longitude;
    double maxLng = origin.longitude > destination.longitude
        ? origin.longitude
        : destination.longitude;

    // Add some padding
    double padding = 0.01;

    _controller?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - padding, minLng - padding),
          northeast: LatLng(maxLat + padding, maxLng + padding),
        ),
        100.0, // padding
      ),
    );
  }

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _showSuggestions = false;
    });

    // Clear existing polylines before drawing new ones
    _clearPolylines();

    try {
      List<Location> locations = await locationFromAddress(query);
      if (locations.isNotEmpty) {
        Location location = locations.first;
        LatLng searchPosition = LatLng(location.latitude, location.longitude);

        // Move camera to searched location
        _controller?.animateCamera(
          CameraUpdate.newLatLngZoom(searchPosition, 16),
        );

        // Get directions from current location to searched location
        if (_locationPermissionGranted) {
          await _getDirections(_currentPosition, searchPosition);
        }
      }
    } catch (e) {
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location not found: $query'),
            backgroundColor: Colors.red.withOpacity(0.8),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  Future<void> _getUserLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      _locationPermissionGranted = true;
      _currentPosition = LatLng(position.latitude, position.longitude);
    });

    _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(_currentPosition, 16),
    );

    // Clear any existing routes when getting user location
    _clearPolylines();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
              Color(0xFF6B73FF),
              Color(0xFF9A9CE3),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 24.0 : 16.0,
                vertical: 8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar with Glassmorphism (Compact)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white.withOpacity(0.1),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Parking Map",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 18,
                              ),
                            ),
                            GestureDetector(
                              onTap: _getUserLocation,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.my_location,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Search Bar with Glassmorphism (Compact Size)
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          color: Colors.white.withOpacity(0.1),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: _onSearchChanged,
                                    onSubmitted: _searchLocation,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 14),
                                    decoration: InputDecoration(
                                      hintText: "Search location...",
                                      hintStyle: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      prefixIcon: const Icon(
                                        Icons.search,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 8,
                                        horizontal: 12,
                                      ),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                if (_isSearching)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  GestureDetector(
                                    onTap: () =>
                                        _searchLocation(_searchController.text),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Icon(
                                        Icons.search,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Search Suggestions
                      if (_showSuggestions && _suggestions.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: Column(
                                children: _suggestions.map((suggestion) {
                                  return ListTile(
                                    leading: const Icon(
                                      Icons.location_on,
                                      color: Colors.white70,
                                      size: 18,
                                    ),
                                    title: Text(
                                      suggestion,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                    onTap: () => _selectSuggestion(suggestion),
                                    dense: true,
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Map Container with Glassmorphism (Larger Size)
                  _buildGlassContainer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: SizedBox(
                        height: size.height *
                            0.55, // 55% of screen height for larger map
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: _currentPosition,
                            zoom: 14,
                          ),
                          polylines: _polylines,
                          myLocationEnabled: _locationPermissionGranted,
                          myLocationButtonEnabled: false,
                          compassEnabled: true,
                          zoomControlsEnabled: false,
                          zoomGesturesEnabled: true,
                          scrollGesturesEnabled: true,
                          rotateGesturesEnabled: true,
                          tiltGesturesEnabled: true,
                          onMapCreated: (GoogleMapController controller) {
                            _controller = controller;
                          },
                          // Ensure the map receives gesture events even when inside a
                          // scrollable parent (SingleChildScrollView).
                          gestureRecognizers: <Factory<
                              OneSequenceGestureRecognizer>>{
                            Factory<OneSequenceGestureRecognizer>(
                                () => EagerGestureRecognizer()),
                          },
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Legend with Glassmorphism
                  _buildGlassContainer(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildLegendItem(
                            Icons.circle, Colors.green, "Available"),
                        _buildLegendItem(Icons.circle, Colors.red, "Full"),
                        _buildLegendItem(
                            Icons.circle, Colors.blue, "Your Location"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Section Header
                  const Text(
                    "Nearby Parking Spots",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 20,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Nearby Parking Spots with Glassmorphism
                  _buildGlassContainer(
                    child: _nearbySpots.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              'No nearby places found.',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.7)),
                            ),
                          )
                        : Column(
                            children: _nearbySpots.asMap().entries.map((entry) {
                              int index = entry.key;
                              Map<String, dynamic> spot = entry.value;
                              return Column(
                                children: [
                                  _buildParkingSpotItem(spot),
                                  if (index < _nearbySpots.length - 1)
                                    const Divider(
                                        color: Colors.white24, height: 32),
                                ],
                              );
                            }).toList(),
                          ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper Methods (same as HomeScreen)

  Widget _buildGlassContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.1),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: child,
        ),
      ),
    );
  }

  Widget _buildLegendItem(IconData icon, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 12),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildParkingSpotItem(Map<String, dynamic> spot) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.local_parking,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                spot["spotName"] ?? spot["name"] ?? "No Name",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (spot["empty_spaces"] != null && spot["total_spaces"] != null)
                    ? "${spot["empty_spaces"]}/${spot["total_spaces"]} available spaces"
                    : spot["available"] ?? "-- available spaces",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              // Show total, filled, and empty spaces
              Row(
                children: [
                  Text(
                    "Total: ${spot["total_spaces"] ?? '--'}",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Filled: ${spot["filled_spaces"] ?? '--'}",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Empty: ${spot["empty_spaces"] ?? '--'}",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              spot["pricePerHour"] != null
                  ? "${spot["pricePerHour"]}/hr"
                  : spot["price"] ?? "",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.navigation,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
