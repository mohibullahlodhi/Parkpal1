import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  late AnimationController _gradientController;
  late AnimationController _typewriterController;
  late AnimationController _subtitleController;
  late AnimationController _fadeController;

  late Animation<double> _typewriterAnimation;
  late Animation<double> _subtitleSlideAnimation;
  late Animation<double> _subtitleFadeAnimation;
  late Animation<double> _fadeInAnimation;

  String _displayedText = '';
  final String _fullText = 'ParkPal';
  final String _subtitle = 'Your Smart Parking Companion';

  @override
  void initState() {
    super.initState();

    // Gradient animation controller (continuous smooth animation)
    _gradientController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    // Main fade controller
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Typewriter animation controller
    _typewriterController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Subtitle animation controller
    _subtitleController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );

    // Initialize animations
    _fadeInAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    _typewriterAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _typewriterController, curve: Curves.easeInOut),
    );

    _subtitleSlideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _subtitleController, curve: Curves.easeOut),
    );

    _subtitleFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _subtitleController, curve: Curves.easeIn),
    );

    // Start animation sequence
    _startAnimationSequence();
  }

  void _startAnimationSequence() async {
    // Start with fade in
    await Future.delayed(const Duration(milliseconds: 500));
    _fadeController.forward();

    // Start typewriter animation
    await Future.delayed(const Duration(milliseconds: 800));
    _typewriterController.forward();

    // Listen to typewriter animation changes
    _typewriterAnimation.addListener(() {
      final progress = _typewriterAnimation.value;
      final currentLength = (_fullText.length * progress).floor();
      setState(() {
        _displayedText = _fullText.substring(0, currentLength);
      });
    });

    // Start subtitle animation after typewriter is halfway done
    _typewriterController.addStatusListener((status) {
      if (_typewriterController.value > 0.6 &&
          !_subtitleController.isAnimating) {
        _subtitleController.forward();
      }

      if (status == AnimationStatus.completed) {
        // Navigate after all animations complete
        Future.delayed(const Duration(milliseconds: 2000), () {
          if (mounted) {
            _navigateToNextScreen();
          }
        });
      }
    });
  }

  void _navigateToNextScreen() {
    // Check if user is authenticated
    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      // User is signed in, navigate to wrapper to check user type
      Navigator.of(context).pushReplacementNamed('/wrapper');
    } else {
      // User is not signed in, navigate to login with smooth transition
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  void dispose() {
    _gradientController.dispose();
    _fadeController.dispose();
    _typewriterController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _gradientController,
          _fadeInAnimation,
          _typewriterAnimation,
          _subtitleSlideAnimation,
          _subtitleFadeAnimation,
        ]),
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: _createAnimatedGradient(),
            ),
            child: Stack(
              children: [
                // Floating particles effect
                _buildFloatingParticles(size),

                // Main content
                Center(
                  child: FadeTransition(
                    opacity: _fadeInAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Main title with typewriter and scale animation
                        Transform.scale(
                          scale: 0.8 + (_typewriterAnimation.value * 0.2),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isTablet ? 40 : 32,
                              vertical: isTablet ? 24 : 20,
                            ),
                            decoration: _buildGlassmorphicDecoration(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _displayedText,
                                  style: TextStyle(
                                    fontSize: isTablet ? 72.0 : 52.0,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 2.5,
                                    shadows: _buildTextShadows(),
                                  ),
                                ),
                                // Animated cursor
                                if (_displayedText.length < _fullText.length)
                                  AnimatedOpacity(
                                    opacity:
                                        (_typewriterAnimation.value * 3) % 2 > 1
                                            ? 1.0
                                            : 0.0,
                                    duration: const Duration(milliseconds: 150),
                                    child: Text(
                                      '|',
                                      style: TextStyle(
                                        fontSize: isTablet ? 72.0 : 52.0,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF6B73FF),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Subtitle with slide and fade animation
                        Transform.translate(
                          offset: Offset(0, _subtitleSlideAnimation.value),
                          child: FadeTransition(
                            opacity: _subtitleFadeAnimation,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              decoration: _buildSubtitleDecoration(),
                              child: Text(
                                _subtitle,
                                style: TextStyle(
                                  fontSize: isTablet ? 22.0 : 18.0,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withOpacity(0.9),
                                  letterSpacing: 1.2,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // Loading indicator with professional animation
                        if (_typewriterController.isCompleted &&
                            _subtitleController.isCompleted)
                          FadeTransition(
                            opacity: _fadeInAnimation,
                            child: _buildLoadingIndicator(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  LinearGradient _createAnimatedGradient() {
    final progress = _gradientController.value;

    // Create smooth color transitions
    final color1 = Color.lerp(
      const Color(0xFF667eea),
      const Color(0xFF764ba2),
      (math.sin(progress * 2 * math.pi) + 1) / 2,
    )!;

    final color2 = Color.lerp(
      const Color(0xFF6B73FF),
      const Color(0xFF9A9CE3),
      (math.cos(progress * 2 * math.pi + math.pi / 2) + 1) / 2,
    )!;

    final color3 = Color.lerp(
      const Color(0xFF764ba2),
      const Color(0xFF667eea),
      (math.sin(progress * 2 * math.pi + math.pi) + 1) / 2,
    )!;

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [color1, color2, color3],
      stops: const [0.0, 0.5, 1.0],
    );
  }

  BoxDecoration _buildGlassmorphicDecoration() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.15),
          Colors.white.withOpacity(0.05),
        ],
      ),
      border: Border.all(
        color: Colors.white.withOpacity(0.2),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  BoxDecoration _buildSubtitleDecoration() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: LinearGradient(
        colors: [
          Colors.white.withOpacity(0.08),
          Colors.white.withOpacity(0.04),
        ],
      ),
      border: Border.all(
        color: Colors.white.withOpacity(0.15),
        width: 1,
      ),
    );
  }

  List<Shadow> _buildTextShadows() {
    return [
      Shadow(
        offset: const Offset(2, 2),
        blurRadius: 8,
        color: const Color(0xFF764ba2).withOpacity(0.6),
      ),
      Shadow(
        offset: const Offset(-1, -1),
        blurRadius: 4,
        color: const Color(0xFF6B73FF).withOpacity(0.4),
      ),
      Shadow(
        offset: const Offset(0, 4),
        blurRadius: 12,
        color: Colors.black.withOpacity(0.3),
      ),
    ];
  }

  Widget _buildFloatingParticles(Size size) {
    return Positioned.fill(
      child: CustomPaint(
        painter: FloatingParticlesPainter(_gradientController.value),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.1),
            Colors.white.withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 2,
        ),
      ),
      child: const CircularProgressIndicator(
        strokeWidth: 3,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}

class FloatingParticlesPainter extends CustomPainter {
  final double animationValue;

  FloatingParticlesPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    // Draw floating particles
    for (int i = 0; i < 20; i++) {
      final x = (size.width * 0.1) +
          (i * size.width * 0.04) +
          math.sin(animationValue * 2 * math.pi + i) * 30;
      final y = (size.height * 0.1) +
          (i * size.height * 0.04) +
          math.cos(animationValue * 1.5 * math.pi + i) * 40;

      final radius = 2.0 + math.sin(animationValue * 3 * math.pi + i) * 1.5;

      if (x >= 0 && x <= size.width && y >= 0 && y <= size.height) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(FloatingParticlesPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
