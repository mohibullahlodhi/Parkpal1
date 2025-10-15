// ...removed stray code...
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'location_picker_screen.dart';

class AddParkingSpotPage extends StatefulWidget {
  const AddParkingSpotPage({super.key});

  @override
  State<AddParkingSpotPage> createState() => _AddParkingSpotPageState();
}

class _AddParkingSpotPageState extends State<AddParkingSpotPage>
    with TickerProviderStateMixin {
  // Store coordinates
  double? _latitude;
  double? _longitude;
  final _formKey = GlobalKey<FormState>();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Text controllers for all fields
  final _spotNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController();
  final _cameraLink1Controller = TextEditingController();
  final _cameraLink2Controller = TextEditingController();

  // Parking type selection
  String _selectedParkingType = 'Car';

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _spotNameController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _cameraLink1Controller.dispose();
    _cameraLink2Controller.dispose();
    super.dispose();
  }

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

  Widget _buildGlassDropdown({
    required String value,
    required List<String> items,
    required String labelText,
    required IconData icon,
    required Function(String?) onChanged,
    bool isRequired = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: DropdownButtonFormField<String>(
            value: value,
            style: const TextStyle(color: Colors.white),
            dropdownColor: const Color(0xFF764ba2),
            decoration: InputDecoration(
              hintText: labelText + (isRequired ? ' *' : ''),
              hintStyle: const TextStyle(color: Colors.white70),
              prefixIcon: Icon(icon, color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
            items: items.map((String item) {
              IconData itemIcon = Icons.directions_car; // default
              if (item == 'Car') itemIcon = Icons.directions_car;
              if (item == 'Bike') itemIcon = Icons.motorcycle;
              if (item == 'Bus') itemIcon = Icons.directions_bus;

              return DropdownMenuItem<String>(
                value: item,
                child: Row(
                  children: [
                    Icon(itemIcon, color: Colors.white70, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      item,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: onChanged,
            validator: isRequired
                ? (value) {
                    if (value == null || value.isEmpty) {
                      return '$labelText is required';
                    }
                    return null;
                  }
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildGlassTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white),
            validator: isRequired
                ? (value) {
                    if (value == null || value.isEmpty) {
                      return '$labelText is required';
                    }
                    return null;
                  }
                : null,
            decoration: InputDecoration(
              hintText: labelText + (isRequired ? ' *' : ''),
              hintStyle: const TextStyle(color: Colors.white70),
              prefixIcon: Icon(icon, color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Scaffold(
      body: Container(
        height: MediaQuery.of(context).size.height,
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
            padding: EdgeInsets.all(isTablet ? 40 : 20),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with back button
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Add Parking Spot',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Main form container
                  _buildGlassContainer(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Spot Information',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Spot Name Field
                          _buildGlassTextField(
                            controller: _spotNameController,
                            labelText: 'Spot Name',
                            icon: Icons.local_parking,
                            isRequired: true,
                          ),

                          // Location Field
                          _buildGlassTextField(
                            controller: _locationController,
                            labelText: 'Location',
                            icon: Icons.location_on,
                            isRequired: true,
                            maxLines: 2,
                          ),

                          // Choose on map action
                          Align(
                            alignment: Alignment.centerLeft,
                            child: InkWell(
                              onTap: () async {
                                final LatLng? picked = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => LocationPickerScreen(
                                      initialPosition: _latitude != null && _longitude != null
                                          ? LatLng(_latitude!, _longitude!)
                                          : null,
                                    ),
                                  ),
                                );
                                if (picked != null) {
                                  setState(() {
                                    _latitude = picked.latitude;
                                    _longitude = picked.longitude;
                                    _locationController.text =
                                        'Lat: ${_latitude}, Lng: ${_longitude}';
                                  });
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.location_on, color: Colors.white70, size: 20),
                                    SizedBox(width: 6),
                                    Text(
                                      'Choose on map',
                                      style: TextStyle(
                                        color: Colors.white,
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Parking Type Field
                          _buildGlassDropdown(
                            value: _selectedParkingType,
                            items: const ['Car', 'Bike', 'Bus'],
                            labelText: 'Parking Type',
                            icon: _selectedParkingType == 'Car'
                                ? Icons.directions_car
                                : _selectedParkingType == 'Bike'
                                    ? Icons.motorcycle
                                    : Icons.directions_bus,
                            isRequired: true,
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedParkingType = newValue!;
                              });
                            },
                          ),

                          // Price Field
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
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
                                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                child: TextFormField(
                                  controller: _priceController,
                                  keyboardType: TextInputType.number,
                                  maxLines: 1,
                                  style: const TextStyle(color: Colors.white),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Price per Hour is required';
                                    }
                                    return null;
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Price per Hour *',
                                    hintStyle:
                                        const TextStyle(color: Colors.white70),
                                    prefixIcon: Container(
                                      padding: const EdgeInsets.all(14),
                                      child: const Text(
                                        '₨',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(15),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(15),
                                      borderSide: const BorderSide(
                                          color: Colors.white, width: 2),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Camera Links Section
                          const Text(
                            'Camera Links',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Camera Link 1 (Required)
                          _buildGlassTextField(
                            controller: _cameraLink1Controller,
                            labelText: 'Camera Link 1',
                            icon: Icons.camera_alt,
                            isRequired: true,
                            keyboardType: TextInputType.url,
                          ),

                          // Camera Link 2 (Optional)
                          _buildGlassTextField(
                            controller: _cameraLink2Controller,
                            labelText: 'Camera Link 2 (Optional)',
                            icon: Icons.video_camera_back,
                            isRequired: false,
                            keyboardType: TextInputType.url,
                          ),

                          const SizedBox(height: 32),

                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.2),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: Colors.white.withOpacity(0.3),
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Add Parking Spot',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      // Show loading state
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(width: 20),
                  Text(
                    'Saving parking spot...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          );
        },
      );

      try {
        // Get current user
        User? currentUser = _auth.currentUser;
        if (currentUser == null) {
          Navigator.pop(context); // Close loading dialog
          _showErrorDialog('Authentication Error', 'Please login again.');
          return;
        }

        // Collect form data
        Map<String, dynamic> parkingSpotData = {
          'agentId': currentUser.uid,
          'agentEmail': currentUser.email,
          'spotName': _spotNameController.text.trim(),
          'location': _locationController.text.trim(),
          'latitude': _latitude,
          'longitude': _longitude,
          'parkingType': _selectedParkingType,
          'pricePerHour': double.tryParse(_priceController.text.trim()) ?? 0.0,
          'cameraLink1': _cameraLink1Controller.text.trim(),
          'cameraLink2': _cameraLink2Controller.text.trim().isEmpty
              ? null
              : _cameraLink2Controller.text.trim(),
          'isAvailable': true,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'active',
        };

        // Save to Firestore collection 'parkingSpots'
        DocumentReference docRef =
            await _firestore.collection('parkingSpots').add(parkingSpotData);

        // Update the document with the generated ID
        await docRef.update({'spotId': docRef.id});

        // Upsert a corresponding parking lot document so Home Screen can find capacity info
        final String lotName = _spotNameController.text.trim();
        final String lotId = 'lot_' + lotName.toLowerCase();
        final DocumentReference lotRef =
            _firestore.collection('parkingLots').doc(lotId);

        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(lotRef);
          if (!snapshot.exists) {
            transaction.set(lotRef, {
              'name': lotName,
              'name_lower': lotName.toLowerCase(),
              'total_spaces': 0,
              'empty_spaces': 0,
              'filled_spaces': 0,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            // Keep existing counts; just ensure name fields stay in sync
            transaction.update(lotRef, {
              'name': lotName,
              'name_lower': lotName.toLowerCase(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        });

        // Persist the stable lotId on the spot for reliable joins
        await docRef.update({'lotId': lotId});

        // Close loading dialog
        Navigator.pop(context);

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${_selectedParkingType} parking spot added successfully!'),
            backgroundColor: Colors.green.withOpacity(0.8),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        // Navigate back
        Navigator.pop(context);
      } catch (e) {
        // Close loading dialog
        Navigator.pop(context);

        // Show error message
        _showErrorDialog(
            'Save Error', 'Failed to save parking spot. Please try again.');
        print('Error saving parking spot: $e');
      }
    }
  }

  // Error dialog method
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 40),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF667eea),
                  ),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
