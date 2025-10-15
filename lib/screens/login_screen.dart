import 'package:flutter/material.dart';
import 'package:flutter_signin_button/flutter_signin_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  String _selectedType = "User"; // default User

  // 🚨 Show Error Dialog
  void _showErrorDialog(String title, String message, IconData icon) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF6A5ACD), // Slate Blue
                  Color(0xFF9370DB), // Medium Slate Blue
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Error Icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 40,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 20),

                // Title
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                // Message
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                // OK Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF6A5ACD),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'OK',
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
        );
      },
    );
  }

  // ✅ Email/Password Sign in
  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      UserCredential cred = await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Check if email is verified
      if (!cred.user!.emailVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Please verify your email before logging in. Check your email for verification link.'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Resend',
              textColor: Colors.white,
              onPressed: () async {
                await cred.user!.sendEmailVerification();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Verification email sent!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            ),
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      final uid = cred.user!.uid;
      final userRef = _database.ref('users/$uid');
      final snapshot = await userRef.get();

      if (!snapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User profile not found.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final dbType = snapshot.child('userType').value as String? ?? 'User';

      if (dbType != _selectedType) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text("You are registered as $dbType, not $_selectedType")),
        );
        setState(() => _isLoading = false);
        return;
      }

      // ✅ Navigate
      if (dbType == 'Agent') {
        Navigator.pushReplacementNamed(context, '/agentHome');
      } else {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (e) {
      print("FirebaseAuth Error Code: ${e.code}");
      print("FirebaseAuth Error Message: ${e.message}");

      // Handle specific error cases with custom popup dialogs
      switch (e.code) {
        case 'user-not-found':
          _showErrorDialog(
            'Account Not Found',
            'Can\'t find an account with this email address. Please check your email or sign up for a new account.',
            Icons.person_search,
          );
          break;
        case 'wrong-password':
        case 'invalid-credential':
          _showErrorDialog(
            'Incorrect Password',
            'The password you entered is incorrect. Please try again or reset your password.',
            Icons.lock_outline,
          );
          break;
        case 'invalid-email':
          _showErrorDialog(
            'Invalid Email',
            'Please enter a valid email address.',
            Icons.email_outlined,
          );
          break;
        case 'too-many-requests':
          _showErrorDialog(
            'Too Many Attempts',
            'Too many failed login attempts. Please try again later.',
            Icons.block,
          );
          break;
        case 'user-disabled':
          _showErrorDialog(
            'Account Disabled',
            'This account has been disabled. Please contact support.',
            Icons.no_accounts,
          );
          break;
        case 'network-request-failed':
          _showErrorDialog(
            'Network Error',
            'Please check your internet connection and try again.',
            Icons.wifi_off,
          );
          break;
        default:
          _showErrorDialog(
            'Login Failed',
            e.message ?? 'An unknown error occurred. Please try again.',
            Icons.error_outline,
          );
      }
    } catch (e) {
      print("General Error: $e");
      _showErrorDialog(
        'Login Error',
        'An unexpected error occurred. Please try again.',
        Icons.error_outline,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ✅ Google Sign In
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Ensure old account session clear
      await GoogleSignIn().signOut();

      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        print("Google Sign-In cancelled by user");
        return null;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCred = await _auth.signInWithCredential(credential);
      final uid = userCred.user!.uid;
      final userRef = _database.ref('users/$uid');
      final snapshot = await userRef.get();

      if (!snapshot.exists) {
        // ✅ save with selected dropdown type (Google accounts are auto-verified)
        await userRef.set({
          'email': userCred.user!.email,
          'displayName': userCred.user!.displayName ?? '',
          'userType': _selectedType,
          'emailVerified': true, // Google accounts are already verified
        });
      } else {
        final dbType = snapshot.child('userType').value as String? ?? 'User';
        if (dbType != _selectedType) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text("You are registered as $dbType, not $_selectedType"),
              backgroundColor: Colors.red,
            ),
          );
          return null;
        }
      }
      return userCred;
    } catch (e) {
      print("Google Sign-In Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Google Sign-In failed: ${e.toString()}"),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ));
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: const Color(0xFF9B7EDE), // Purple background
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 60.0 : 24.0,
              vertical: 20.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // App Logo/Name
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 30),
                    child: Text(
                      'ParkPal',
                      style: TextStyle(
                        fontSize: isTablet ? 32 : 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),

                  // Login Illustration
                  Container(
                    height: isTablet ? 250 : 200,
                    width: isTablet ? 250 : 200,
                    margin: const EdgeInsets.only(bottom: 40),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        "assets/images/login_illustration.png",
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.person,
                              size: 80,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // User Type Dropdown - Visible and functional
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.symmetric(horizontal: isTablet ? 40 : 24)
                        .copyWith(bottom: 20),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.grey.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedType,
                        icon: const Icon(Icons.keyboard_arrow_down,
                            color: Colors.grey),
                        isExpanded: true,
                        items: ['User', 'Agent']
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setState(() => _selectedType = val!);
                        },
                      ),
                    ),
                  ),

                  // Email Field - Direct rounded white input
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        hintText: 'Enter your e-mail address',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),
                        prefixIcon: Icon(
                          Icons.email_outlined,
                          color: Colors.grey.shade400,
                          size: 22,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide(
                            color: Colors.grey.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(
                            color: Color(0xFF9B7EDE),
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                      ),
                      validator: (value) =>
                          value == null || !value.contains('@')
                              ? 'Enter a valid email'
                              : null,
                    ),
                  ),

                  // Password Field - Direct rounded white input
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),
                        prefixIcon: Icon(
                          Icons.lock_outline,
                          color: Colors.grey.shade400,
                          size: 22,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide(
                            color: Colors.grey.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(
                            color: Color(0xFF9B7EDE),
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                      ),
                      validator: (value) => value != null && value.length < 6
                          ? 'Min 6 characters'
                          : null,
                    ),
                  ),

                  // Forgot Password Link - Centered
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/forgot');
                      },
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          color: Color(0xFFE53935),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Sign In Button - Fixed visibility
                  Container(
                    width: double.infinity,
                    height: 54,
                    margin:
                        EdgeInsets.symmetric(horizontal: isTablet ? 40 : 24),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color.fromARGB(255, 100, 58, 199),
                        foregroundColor:
                            const Color.fromARGB(255, 255, 255, 255),
                        elevation: 2,
                        shadowColor: Colors.black26,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'SignIn',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // OR Divider
                  Container(
                    margin:
                        EdgeInsets.symmetric(horizontal: isTablet ? 60 : 40),
                    child: Row(
                      children: [
                        Expanded(
                          child: Divider(
                            thickness: 1,
                            color: Colors.white.withOpacity(0.4),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '--or--',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            thickness: 1,
                            color: Colors.white.withOpacity(0.4),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Google Sign In Button
                  Container(
                    width: double.infinity,
                    height: 54,
                    margin:
                        EdgeInsets.symmetric(horizontal: isTablet ? 40 : 24),
                    child: SignInButton(
                      Buttons.Google,
                      text: "Continue with Google",
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      onPressed: () async {
                        final userCred = await signInWithGoogle();
                        if (userCred != null) {
                          final snapshot = await _database
                              .ref('users/${userCred.user!.uid}')
                              .get();
                          final dbType =
                              snapshot.child('userType').value as String? ??
                                  'User';
                          if (dbType == 'Agent') {
                            Navigator.pushReplacementNamed(
                                context, '/agentHome');
                          } else {
                            Navigator.pushReplacementNamed(context, '/home');
                          }
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Create Account Button
                  Container(
                    width: double.infinity,
                    height: 54,
                    margin:
                        EdgeInsets.symmetric(horizontal: isTablet ? 40 : 24),
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushNamed(context, '/signup'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: Colors.white,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        "Don't have account? create new",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  // Hidden Debug Button
                  const SizedBox(height: 0),
                  SizedBox(
                    width: 0,
                    height: 0,
                    child: TextButton(
                      onPressed: () async {
                        try {
                          print("Testing Firebase connection...");
                          final testRef = _database.ref('test');
                          await testRef.set(
                              {'timestamp': DateTime.now().toIso8601String()});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Firebase connection successful!"),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          print("Firebase test error: $e");
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Firebase error: ${e.toString()}"),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: const Text(""),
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
}
