import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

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
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _getAgentReservations(
      String agentEmail) async {
    try {
      // 🔍 DEBUG: Print the agent email being searched
      print('🔍 DEBUG - Searching reservations for agent: "$agentEmail"');

      // 🔍 DEBUG: First check if we can access Firestore at all
      print('🔍 DEBUG - Testing Firestore connection...');
      final testQuery = await FirebaseFirestore.instance
          .collection('parkingSpots')
          .limit(1)
          .get();
      print(
          '🔍 DEBUG - Firestore connection test: ${testQuery.docs.length} docs found');

      // Step 1: Get parking spots owned by this agent
      final parkingSpotsQuery = await FirebaseFirestore.instance
          .collection('parkingSpots')
          .where('agentEmail', isEqualTo: agentEmail)
          .get();

      print(
          '🔍 DEBUG - Found ${parkingSpotsQuery.docs.length} parking spots for agent');

      // 🔍 DEBUG: Print all parking spots data
      for (var doc in parkingSpotsQuery.docs) {
        final data = doc.data() as Map<String, dynamic>;
        print('🔍 DEBUG - Parking Spot ${doc.id}: $data');
        print('   - agentEmail: "${data['agentEmail']}"');
        print('   - spotName: "${data['spotName']}"');
      }

      // Step 2: Extract spot names owned by the agent
      final agentSpotNames = parkingSpotsQuery.docs
          .map((doc) =>
              (doc.data() as Map<String, dynamic>)['spotName'] as String?)
          .where((name) => name != null)
          .cast<String>()
          .toSet()
          .toList();

      print('🔍 DEBUG - Agent owns these spots: $agentSpotNames');

      if (agentSpotNames.isEmpty) {
        print('🔍 DEBUG - No spots found for agent, returning empty list');
        return [];
      }

      // Step 3: Get all reservations
      final reservationsQuery =
          await FirebaseFirestore.instance.collection('reservations').get();

      print(
          '🔍 DEBUG - Found ${reservationsQuery.docs.length} total reservations');

      // Step 4: Filter reservations for agent's spots and extract relevant info
      final agentReservations = <Map<String, dynamic>>[];

      for (var reservationDoc in reservationsQuery.docs) {
        final reservationData = reservationDoc.data() as Map<String, dynamic>;
        print(
            '🔍 DEBUG - Checking reservation ${reservationDoc.id}: $reservationData');

        final spotName = reservationData['parkingSpotName']
            as String?; // Fixed: was 'spotName'
        final customerName =
            reservationData['userName'] as String?; // Fixed: was 'customerName'
        final selectedSpot = reservationData['selectedSpot'] as String?;
        final duration =
            reservationData['hoursReserved'] as int?; // Fixed: was 'duration'
        final timestamp = reservationData['reservationTime']
            as Timestamp?; // Fixed: was 'timestamp'

        print(
            '🔍 DEBUG - Reservation spotName: "$spotName" vs Agent spots: $agentSpotNames');

        // Check if this reservation is for one of the agent's spots
        if (spotName != null && agentSpotNames.contains(spotName)) {
          print('🔍 DEBUG - ✅ MATCH FOUND: $spotName for $customerName');
        } else {
          print(
              '🔍 DEBUG - ❌ NO MATCH: spotName="$spotName" not in agent spots');
        }

        if (spotName != null && agentSpotNames.contains(spotName)) {
          agentReservations.add({
            'reservationId': reservationDoc.id,
            'customerName': customerName ?? 'Unknown User',
            'spotName': spotName,
            'selectedSpot': selectedSpot ?? 'N/A',
            'duration': duration ?? 0,
            'timestamp': timestamp,
            'reservationData': reservationData,
          });
        }
      }

      print('🔍 DEBUG - Final agent reservations: ${agentReservations.length}');

      // Sort by timestamp (newest first)
      agentReservations.sort((a, b) {
        final aTime = a['timestamp'] as Timestamp?;
        final bTime = b['timestamp'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      return agentReservations;
    } catch (e) {
      print('❌ ERROR fetching agent reservations: $e');
      return [];
    }
  }

  Widget _buildGlassContainer({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    // Check if user is logged in
    if (user == null || user.email == null) {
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
            child: Column(
              children: [
                // Header with back button
                Padding(
                  padding: EdgeInsets.all(isTablet ? 40 : 20),
                  child: Row(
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
                        'Bookings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _buildGlassContainer(
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.login,
                            size: 64,
                            color: Colors.white70,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Authentication Required',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Please log in to view your reservations',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
                        'Bookings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Agent Reservations List
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _getAgentReservations(user.email!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildGlassContainer(
                          child: const Center(
                            child:
                                CircularProgressIndicator(color: Colors.white),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return _buildGlassContainer(
                          child: Center(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 64,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Error: ${snapshot.error}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final reservations = snapshot.data ?? [];

                      if (reservations.isEmpty) {
                        return _buildGlassContainer(
                          child: Center(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.book_online,
                                  size: 64,
                                  color: Colors.white70,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No Reservations Yet',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Reservations for your parking spots will appear here',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 20),
                                // 🔍 DEBUG: Show some debug info when empty
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Text(
                                    'Debug: Check console for detailed logs\nUser: ${user.email}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: reservations.asMap().entries.map(
                          (entry) {
                            final index = entry.key;
                            final reservation = entry.value;
                            final customerName =
                                reservation['customerName'] as String;
                            final spotName = reservation['spotName'] as String;
                            final selectedSpot =
                                reservation['selectedSpot'] as String;
                            final duration = reservation['duration'] as int;
                            final timestamp =
                                reservation['timestamp'] as Timestamp?;

                            // Format duration
                            final durationText = '${duration}h';

                            // Format timestamp
                            String timeText = 'Unknown time';
                            if (timestamp != null) {
                              final date = timestamp.toDate();
                              timeText =
                                  '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
                            }

                            return TweenAnimationBuilder<double>(
                              duration: Duration(
                                  milliseconds: (800 + (index * 200)).round()),
                              tween: Tween(begin: 0.0, end: 1.0),
                              builder: (context, value, child) {
                                return Transform.translate(
                                  offset: Offset(0, 50 * (1 - value)),
                                  child: Opacity(
                                    opacity: value,
                                    child: _buildGlassContainer(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.white
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: const Icon(
                                                  Icons.book_online,
                                                  color: Colors.white,
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Customer: $customerName',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Parking Lot: $spotName',
                                                      style: const TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'Spot: $selectedSpot',
                                                      style: const TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.green
                                                      .withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: Colors.green
                                                        .withOpacity(0.3),
                                                  ),
                                                ),
                                                child: Text(
                                                  durationText,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withOpacity(0.05),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withOpacity(0.1),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.access_time,
                                                  color: Colors.white70,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Reserved on: $timeText',
                                                  style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
