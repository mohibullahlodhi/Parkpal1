import 'package:parkpal1/screens/landing_screen.dart';
import 'package:parkpal1/screens/main_navigation_screen.dart';
import 'package:parkpal1/screens/login_screen.dart';
import 'package:parkpal1/screens/signup_screen.dart';
import 'package:parkpal1/screens/wrapper_screen.dart';
import 'package:parkpal1/screens/forgot_password_screen.dart';
import 'package:parkpal1/screens/agentscreens/agent_home_screen.dart';
import 'package:parkpal1/screens/WalletScreen.dart';
import 'package:parkpal1/screens/tasks_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:parkpal1/screens/agentscreens/booking.dart';
import 'package:parkpal1/screens/agentscreens/parkingspot.dart';
import 'package:parkpal1/screens/agentscreens/earning.dart';
import 'package:parkpal1/screens/agentscreens/Manage_Spot.dart';
import 'package:parkpal1/screens/agentscreens/reviews.dart';

import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParkPal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: false),
      initialRoute: '/',
      routes: {
        '/': (_) => const LandingScreen(),
        '/wrapper': (_) => const WrapperScreen(),
        '/home': (_) => const MainNavigationScreen(),
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignUpScreen(),
        '/task': (_) => const TasksScreen(),
        '/wallet': (_) => const WalletScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/agentHome': (_) => const AgentHomeScreen(),
        '/addSpot': (context) => const AddParkingSpotPage(),
        '/manageSpots': (context) => const ManageSpotsPage(),
        '/manageBookings': (context) => const BookingsPage(),
        '/earnings': (context) => const EarningsPage(),
        '/reviews': (context) => const ReviewsPage(),
      },
    );
  }
}
