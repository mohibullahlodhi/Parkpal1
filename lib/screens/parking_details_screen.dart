import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';

class ParkingDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> parkingSpot;

  const ParkingDetailsScreen({super.key, required this.parkingSpot});

  @override
  State<ParkingDetailsScreen> createState() => _ParkingDetailsScreenState();
}

class _ParkingDetailsScreenState extends State<ParkingDetailsScreen> {
  final TextEditingController _hoursController = TextEditingController();
  Map<String, dynamic>? _lotInfo;
  Map<String, dynamic>? _regionBreakdown;
  String? _selectedSpot;
  String? _lotDocumentId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchParkingLotInfo();
  }

  Future<void> _fetchParkingLotInfo() async {
    final lotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingLots').get();
    for (var doc in lotsSnapshot.docs) {
      final lotName = (doc.data()['name'] ?? '').toString().toLowerCase();
      if (lotName == (widget.parkingSpot['spotName'] ?? '').toLowerCase()) {
        setState(() {
          _lotInfo = doc.data();
          _regionBreakdown =
              doc.data()['region_breakdown'] as Map<String, dynamic>?;
          _lotDocumentId = doc.id;
        });
        break;
      }
    }
  }

  Future<void> _reserveSpot() async {
    if (_hoursController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter number of hours'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_selectedSpot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a parking spot'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final hours = int.tryParse(_hoursController.text);
    if (hours == null || hours <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number of hours'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Check if selected spot is already reserved
    if (_regionBreakdown != null && _regionBreakdown![_selectedSpot!] == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'This spot is already reserved. Please select another spot.'),
          duration: Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      // Calculate total price
      final pricePerHour = widget.parkingSpot['pricePerHour'] ?? 0;
      final totalPrice = pricePerHour * hours;

      // Create reservation
      final reservation = {
        'userId': user.uid,
        'userName': user.displayName ?? 'Unknown User',
        'userEmail': user.email ?? '',
        'parkingSpotName': widget.parkingSpot['spotName'],
        'parkingSpotLocation': widget.parkingSpot['location'],
        'selectedSpot': _selectedSpot,
        'pricePerHour': pricePerHour,
        'hoursReserved': hours,
        'totalPrice': totalPrice,
        'reservationTime': FieldValue.serverTimestamp(),
        'status': 'active',
      };

      // Add reservation to Firestore
      await FirebaseFirestore.instance
          .collection('reservations')
          .add(reservation);

      // Update specific spot in region_breakdown and parking lot spaces
      if (_lotDocumentId != null && _selectedSpot != null) {
        final lotDoc = FirebaseFirestore.instance
            .collection('parkingLots')
            .doc(_lotDocumentId!);

        // Update the specific spot to reserved (0)
        await lotDoc.update({
          'region_breakdown.$_selectedSpot': 0,
          'empty_spaces': FieldValue.increment(-1),
          'filled_spaces': FieldValue.increment(1),
        });
      }

      // Create notification
      final notification = {
        'userId': user.uid,
        'title': 'Parking Reserved Successfully',
        'message':
            'You have successfully reserved spot $_selectedSpot at ${widget.parkingSpot['spotName']} for $hours hours.',
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'type': 'reservation_success',
        'reservationDetails': reservation,
      };

      await FirebaseFirestore.instance
          .collection('notifications')
          .add(notification);

      // Show success dialog that user must acknowledge
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext dialogContext) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 60,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Reservation Successful!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Location: ${widget.parkingSpot['spotName']}\nSpot: $_selectedSpot\nHours: $hours\nTotal: \$${totalPrice}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(dialogContext).pop(); // Close dialog
                        Navigator.of(context).pop(); // Go back to home
                      },
                      child: const Text(
                        'OK',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error reserving spot: $e'),
          duration: const Duration(seconds: 4),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pricePerHour = widget.parkingSpot['pricePerHour'] ?? 0;
    final hours = int.tryParse(_hoursController.text) ?? 0;
    final totalPrice = pricePerHour * hours;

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
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // App Bar
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const Text(
                        'Parking Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Parking Details Card
                  _buildGlassContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Parking Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: widget.parkingSpot['imageUrl'] != null
                              ? Image.network(
                                  widget.parkingSpot['imageUrl'],
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: double.infinity,
                                  height: 200,
                                  color: Colors.white24,
                                  child: const Icon(
                                    Icons.local_parking,
                                    color: Colors.white,
                                    size: 60,
                                  ),
                                ),
                        ),

                        const SizedBox(height: 16),

                        // Parking Name
                        Text(
                          widget.parkingSpot['spotName'] ?? 'Unknown Parking',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Location
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: Colors.white70, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.parkingSpot['location'] ??
                                    'Location not specified',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Price per hour
                        Row(
                          children: [
                            const Icon(Icons.attach_money,
                                color: Colors.white70, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Price: \$${pricePerHour}/hour',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Lot Information
                        if (_lotInfo != null) ...[
                          const Text(
                            'Lot Information',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatCard(
                                  'Total Spaces',
                                  _lotInfo!['total_spaces']?.toString() ??
                                      '--'),
                              _buildStatCard(
                                  'Empty Spaces',
                                  _lotInfo!['empty_spaces']?.toString() ??
                                      '--'),
                              _buildStatCard(
                                  'Filled Spaces',
                                  _lotInfo!['filled_spaces']?.toString() ??
                                      '--'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Reservation Section
                  _buildGlassContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reserve Parking Spot',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Hours Input
                        const Text(
                          'Number of Hours',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _hoursController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Enter hours (e.g., 2)',
                            hintStyle:
                                TextStyle(color: Colors.white.withOpacity(0.6)),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.3)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.3)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Colors.white),
                            ),
                          ),
                          onChanged: (value) {
                            setState(() {}); // Refresh to update total price
                          },
                        ),

                        const SizedBox(height: 16),

                        // Spot Selection
                        if (_regionBreakdown != null) ...[
                          const Text(
                            'Select Parking Spot',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Available Spots:',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children:
                                      _regionBreakdown!.entries.map((entry) {
                                    final spot = entry.key;
                                    final isAvailable = entry.value == 1;
                                    final isSelected = _selectedSpot == spot;

                                    return GestureDetector(
                                      onTap: isAvailable
                                          ? () {
                                              setState(() {
                                                _selectedSpot = spot;
                                              });
                                            }
                                          : null,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.green
                                              : isAvailable
                                                  ? Colors.white
                                                      .withOpacity(0.2)
                                                  : Colors.red.withOpacity(0.3),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: isSelected
                                                ? Colors.green
                                                : isAvailable
                                                    ? Colors.white
                                                        .withOpacity(0.4)
                                                    : Colors.red
                                                        .withOpacity(0.6),
                                            width: 2,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              spot.toUpperCase(),
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Icon(
                                              isAvailable
                                                  ? (isSelected
                                                      ? Icons.check_circle
                                                      : Icons.local_parking)
                                                  : Icons.block,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                if (_selectedSpot != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle,
                                            color: Colors.green, size: 16),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Selected: ${_selectedSpot!.toUpperCase()}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        const SizedBox(height: 16),

                        // Total Price Display
                        if (hours > 0) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Price:',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '\$${totalPrice}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Reserve Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _reserveSpot,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF667eea),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator()
                                : const Text(
                                    'Reserve',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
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

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _hoursController.dispose();
    super.dispose();
  }
}
