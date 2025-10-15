import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:parkpal1/screens/main_navigation_screen.dart';
import 'package:parkpal1/screens/login_screen.dart';
import 'package:parkpal1/screens/agentscreens/agent_home_screen.dart';

class WrapperScreen extends StatefulWidget {
  const WrapperScreen({super.key});

  @override
  State<WrapperScreen> createState() => _WrapperScreenState();
}

class _WrapperScreenState extends State<WrapperScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;

          // Check if email is verified (skip for Google users as they're auto-verified)
          if (!user.emailVerified &&
              !user.providerData
                  .any((provider) => provider.providerId == 'google.com')) {
            return const LoginScreen();
          }

          final userRef = _database.ref('users/${user.uid}');

          return FutureBuilder<DataSnapshot>(
            future: userRef.get(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (userSnapshot.hasError || !userSnapshot.data!.exists) {
                // If no user profile, force login
                return const LoginScreen();
              }

              final Map userData = userSnapshot.data!.value as Map? ?? {};
              final userType = userData['userType'] as String? ?? 'User';

              if (userType == 'Agent') {
                return const AgentHomeScreen();
              } else {
                return const MainNavigationScreen();
              }
            },
          );
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
