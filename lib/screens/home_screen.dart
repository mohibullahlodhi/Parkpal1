import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:ui';
import 'profile_screen.dart';
import 'MapScreen.dart';
import 'tasks_screen.dart';
import 'WalletScreen.dart';
import 'parking_details_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool showBottomNav;

  const HomeScreen({super.key, this.showBottomNav = true});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Helper to fetch parking lot info by name (normalized)
  Future<Map<String, dynamic>?> fetchParkingLotInfo(String name) async {
    final normalized = name.toString().toLowerCase().trim();

    // First try direct indexed lookup using name_lower (fast when present)
    try {
      final query = await FirebaseFirestore.instance
          .collection('parkingLots')
          .where('name_lower', isEqualTo: normalized)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) return query.docs.first.data();
    } catch (_) {
      // ignore and fallback to scanning all lots below
    }

    // Fallback: fetch lots and compare normalized names in memory
    final lotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingLots').get();
    for (final doc in lotsSnapshot.docs) {
      final data = doc.data();
      final lotName = (data['name'] ?? '').toString().toLowerCase().trim();
      final lotNameLowerField =
          (data['name_lower'] ?? '').toString().toLowerCase().trim();
      if (lotName == normalized || lotNameLowerField == normalized) {
        return data;
      }
    }

    return null;
  }

  int _selectedIndex = 0;

  List<Map<String, dynamic>> _filteredNearbySpots = [];

  List<Map<String, dynamic>> _popularSpots = [];
  Map<String, Map<String, dynamic>> _popularLotInfo = {};
  Timer? _popularTimer;

  @override
  void initState() {
    super.initState();
    _fetchPopularSpotsAndLots();
    _popularTimer = Timer.periodic(Duration(seconds: 10), (timer) {
      _fetchPopularSpotsAndLots();
    });
  }

  @override
  void dispose() {
    _popularTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchPopularSpotsAndLots() async {
    // Fetch lots and build maps keyed by lotId and normalized name
    final lotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingLots').get();
    final Map<String, Map<String, dynamic>> lotsById = {
      for (final d in lotsSnapshot.docs) d.id: d.data()
    };
    final Map<String, Map<String, dynamic>> lotsByNameLower = {
      for (final d in lotsSnapshot.docs)
        ((d.data()['name_lower'] ?? (d.data()['name'] ?? ''))
            .toString()
            .toLowerCase()
            .trim()): d.data()
    };

    // Fetch spots and enrich with lot capacity data
    final spotsSnapshot =
        await FirebaseFirestore.instance.collection('parkingSpots').get();
    final List<Map<String, dynamic>> spots =
        spotsSnapshot.docs.map((doc) => doc.data()).map((spot) {
      final String? lotId = (spot['lotId'] as String?)?.trim();
      Map<String, dynamic>? lot;
      if (lotId != null && lotId.isNotEmpty) {
        lot = lotsById[lotId];
      }
      lot ??= lotsByNameLower[
          (spot['spotName'] ?? '').toString().toLowerCase().trim()];
      return {
        ...spot,
        'total_spaces': lot != null ? lot['total_spaces'] : null,
        'empty_spaces': lot != null ? lot['empty_spaces'] : null,
        'filled_spaces': lot != null ? lot['filled_spaces'] : null,
      };
    }).toList();

    setState(() {
      _popularSpots = spots;
      _popularLotInfo = lotsById;
    });
  }

  Future<void> fetchAndShowParkingSpotsByType(String type) async {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('parkingSpots')
        .where('parkingType', isEqualTo: type)
        .get();
    setState(() {
      _filteredNearbySpots =
          querySnapshot.docs.map((doc) => doc.data()).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String displayName = user?.displayName ?? "Brandon";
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
                vertical: 10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar with Glassmorphism
                  _buildGlassContainer(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProfileScreen()),
                            );
                          },
                          child: Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/home/user.png',
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                      width: 40,
                                      height: 40,
                                      color: Colors.white24,
                                      child: const Icon(
                                        Icons.person,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Hi $displayName,",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    "Find your perfect parking spot",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationsScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Stack(
                              children: [
                                const Icon(
                                  Icons.notifications_none,
                                  color: Colors.white,
                                ),
                                StreamBuilder<QuerySnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('notifications')
                                      .where('userId',
                                          isEqualTo: FirebaseAuth
                                              .instance.currentUser?.uid)
                                      .where('read', isEqualTo: false)
                                      .snapshots(),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData ||
                                        snapshot.data!.docs.isEmpty) {
                                      return const SizedBox();
                                    }
                                    final unreadCount =
                                        snapshot.data!.docs.length;
                                    if (unreadCount == 0)
                                      return const SizedBox();

                                    return Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Text(
                                          unreadCount > 9
                                              ? '9+'
                                              : unreadCount.toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Park Easy & Safety section
                  _buildGlassContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "  Park Easy & Safety",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _parkButton(
                              icon: Icons.directions_car,
                              title: 'Car',
                              onTap: () =>
                                  fetchAndShowParkingSpotsByType('Car'),
                            ),
                            _parkButton(
                              icon: Icons.pedal_bike,
                              title: 'Bike',
                              onTap: () =>
                                  fetchAndShowParkingSpotsByType('Bike'),
                            ),
                            _parkButton(
                              icon: Icons.directions_bus,
                              title: 'Bus',
                              onTap: () =>
                                  fetchAndShowParkingSpotsByType('Bus'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: "Find parking space...",
                              hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.6)),
                              prefixIcon: Icon(
                                Icons.search,
                                color: Colors.white.withOpacity(0.7),
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 10,
                              ),
                            ),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Select Room Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Popular Places",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 20,
                        ),
                      ),
                      Text(
                        "See All",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: _popularSpots.isEmpty
                        ? Center(
                            child: Text('No popular places found.',
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.7))))
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _popularSpots.length,
                            itemBuilder: (context, index) {
                              final spot = _popularSpots[index];
                              return Container(
                                width: 260,
                                margin: const EdgeInsets.only(right: 16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: Colors.white.withOpacity(0.1),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    // Upper half: parking name
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 18),
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(20),
                                          topRight: Radius.circular(20),
                                        ),
                                        color: Colors.white.withOpacity(0.15),
                                      ),
                                      child: Center(
                                        child: Text(
                                          spot['spotName'] ?? 'No Name',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    // Lower half: all other info
                                    Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      spot['location'] ?? '',
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.7),
                                                        fontSize: 12,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          spot['total_spaces'] !=
                                                                  null
                                                              ? 'Total: ${spot['total_spaces']}'
                                                              : 'Total: --',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withOpacity(
                                                                    0.8),
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        Text(
                                                          spot['empty_spaces'] !=
                                                                  null
                                                              ? 'Empty: ${spot['empty_spaces']}'
                                                              : 'Empty: --',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withOpacity(
                                                                    0.8),
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        Text(
                                                          spot['filled_spaces'] !=
                                                                  null
                                                              ? 'Filled: ${spot['filled_spaces']}'
                                                              : 'Filled: --',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withOpacity(
                                                                    0.8),
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                spot['pricePerHour'] != null
                                                    ? '${spot['pricePerHour']}/hr'
                                                    : '',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (index != _popularSpots.length - 1)
                                            const Divider(
                                                color: Colors.white24,
                                                height: 2),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 16),

                  // Nearby Places Section
                  _buildGlassContainer(
                    child: _filteredNearbySpots.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              'No nearby places found.',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.7)),
                            ),
                          )
                        : Column(
                            children: List.generate(_filteredNearbySpots.length,
                                (index) {
                              final spot = _filteredNearbySpots[index];
                              return FutureBuilder<Map<String, dynamic>?>(
                                future:
                                    fetchParkingLotInfo(spot['spotName'] ?? ''),
                                builder: (context, snapshot) {
                                  final lot = snapshot.data;
                                  print(
                                      'SpotName: \'${spot['spotName']}\', Lot name: ${lot != null ? lot['name'] : 'null'}, Lot data: $lot'); // Debug print
                                  return Column(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ParkingDetailsScreen(
                                                parkingSpot: spot,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: spot['imageUrl'] != null
                                                  ? Image.network(
                                                      spot['imageUrl'],
                                                      width: 60,
                                                      height: 60,
                                                      fit: BoxFit.cover,
                                                    )
                                                  : Container(
                                                      width: 60,
                                                      height: 60,
                                                      color: Colors.white24,
                                                      child: const Icon(
                                                        Icons.local_parking,
                                                        color: Colors.white,
                                                        size: 20,
                                                      ),
                                                    ),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    spot['spotName'] ??
                                                        'No Name',
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 14,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    spot['location'] ?? '',
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withOpacity(0.7),
                                                      fontSize: 12,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: [
                                                      Text(
                                                        lot != null &&
                                                                lot['total_spaces'] !=
                                                                    null
                                                            ? 'Total: ${lot['total_spaces']}'
                                                            : 'Total: --',
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withOpacity(0.8),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Text(
                                                        lot != null &&
                                                                lot['empty_spaces'] !=
                                                                    null
                                                            ? 'Empty: ${lot['empty_spaces']}'
                                                            : 'Empty: --',
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withOpacity(0.8),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Text(
                                                        lot != null &&
                                                                lot['filled_spaces'] !=
                                                                    null
                                                            ? 'Filled: ${lot['filled_spaces']}'
                                                            : 'Filled: --',
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withOpacity(0.8),
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              spot['pricePerHour'] != null
                                                  ? '${spot['pricePerHour']}/hr'
                                                  : '',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (index !=
                                          _filteredNearbySpots.length - 1)
                                        const Divider(
                                            color: Colors.white24, height: 32),
                                    ],
                                  );
                                },
                              );
                            }),
                          ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),

      // Bottom Navigation Bar - Only show if showBottomNav is true
      bottomNavigationBar: widget.showBottomNav
          ? Container(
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
              child: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withOpacity(0.2),
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: BottomNavigationBar(
                      currentIndex: _selectedIndex,
                      onTap: (index) {
                        setState(() {
                          _selectedIndex = index;
                        });

                        if (index == 1) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const MapScreen()),
                          ).then((_) {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          });
                        } else if (index == 2) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const TasksScreen()),
                          ).then((_) {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          });
                        } else if (index == 3) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const WalletScreen()),
                          ).then((_) {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          });
                        } else if (index == 4) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const ProfileScreen()),
                          ).then((_) {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          });
                        }
                      },
                      // Glassmorphic styling with gradient colors
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      type: BottomNavigationBarType.fixed,
                      selectedItemColor: Colors.white,
                      unselectedItemColor: Colors.white.withOpacity(0.6),
                      selectedIconTheme: const IconThemeData(
                        color: Colors.white,
                        size: 24,
                      ),
                      unselectedIconTheme: IconThemeData(
                        color: Colors.white.withOpacity(0.6),
                        size: 22,
                      ),
                      showUnselectedLabels: true,
                      selectedLabelStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      unselectedLabelStyle: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                      ),
                      items: const [
                        BottomNavigationBarItem(
                            icon: Icon(Icons.home), label: 'Home'),
                        BottomNavigationBarItem(
                            icon: Icon(Icons.explore), label: 'Explore'),
                        BottomNavigationBarItem(
                            icon: Icon(Icons.check_circle), label: 'Tasks'),
                        BottomNavigationBarItem(
                            icon: Icon(Icons.wallet), label: 'Wallet'),
                        BottomNavigationBarItem(
                            icon: Icon(Icons.person), label: 'Profile'),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  // Helper Methods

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

  // Update _parkButton to accept onTap
  Widget _parkButton(
      {required IconData icon,
      required String title,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Helper to show fetched spots in a dialog
  void _showSpotsDialog(String title, List<Map<String, dynamic>> spots) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            child: spots.isEmpty
                ? const Text('No spots found.')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: spots.length,
                    itemBuilder: (context, index) {
                      final spot = spots[index];
                      return ListTile(
                        title: Text(spot['spotName'] ?? 'No Name'),
                        subtitle: Text(spot['location'] ?? ''),
                        trailing: Text(spot['pricePerHour']?.toString() ?? ''),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _popularCard({
    required String image,
    required String title,
    required String address,
    required int spots,
    required String time,
    required String rate,
  }) {
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background Image (use Image.asset with fallback)
            SizedBox(
              height: 200,
              width: double.infinity,
              child: Image.asset(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 200,
                  color: Colors.black26,
                ),
              ),
            ),
            // Glassmorphic Overlay
            Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            // Content
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    address,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "$spots spots",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        rate,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nearbyPlaceItem({
    required String image,
    required String title,
    required String address,
    required String time,
    required int spots,
    required String price,
  }) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            image,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 60,
              height: 60,
              color: Colors.white24,
              child: const Icon(
                Icons.image_not_supported,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                address,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    time,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "$spots spots",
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
        Text(
          price,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
