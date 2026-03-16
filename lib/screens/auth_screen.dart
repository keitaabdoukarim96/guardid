import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/auth_provider.dart';
import '../providers/password_provider.dart';
import '../providers/theme_provider.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _canCheckBiometrics = false;
  String? _errorMessage;
  int _failedAttempts = 0;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimation();
    _checkBiometrics();
  }

  void _initAnimation() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  Future<void> _checkBiometrics() async {
    try {
      _canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (_canCheckBiometrics && isDeviceSupported) {
        _authenticate();
      } else {
        // Si pas de biométrie disponible, aller directement à l'accueil
        _navigateToHome();
      }
    } on PlatformException catch (e) {
      setState(() {
        _errorMessage = 'Erreur de configuration biometrique: ${e.message}';
      });
      // En cas d'erreur, aller à l'accueil après un délai
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) _navigateToHome();
      });
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authentifiez-vous pour acceder a vos mots de passe',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );

      if (authenticated) {
        _navigateToHome();
      } else {
        setState(() {
          _failedAttempts++;
          if (_failedAttempts >= 3) {
            _errorMessage = 'Trop de tentatives echouees';
          }
        });
      }
    } on PlatformException catch (e) {
      setState(() {
        _errorMessage = _getErrorMessage(e.code);
      });
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'NotAvailable':
        return 'Authentification biometrique non disponible';
      case 'NotEnrolled':
        return 'Aucune empreinte configuree sur l\'appareil';
      case 'LockedOut':
        return 'Trop de tentatives. Reessayez plus tard.';
      case 'PermanentlyLockedOut':
        return 'Biometrie bloquee. Utilisez votre code PIN.';
      default:
        return 'Erreur d\'authentification';
    }
  }

  void _navigateToHome() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.0, 0.1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  void _logout() {
    Provider.of<AuthProvider>(context, listen: false).logout();
    Provider.of<PasswordProvider>(context, listen: false).clearPasswords();
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final authProvider = Provider.of<AuthProvider>(context);
    final userName = authProvider.currentUser?.fullName.split(' ').first ?? 'Utilisateur';

    return Scaffold(
      body: Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ThemeProvider.primaryColor,
              ThemeProvider.primaryColor.withAlpha(200),
              const Color(0xFF5D0A15),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                const Spacer(flex: 1),
                // Logo et titre
                _buildHeader(userName)
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .slideY(begin: -0.2, end: 0),
                const Spacer(flex: 1),
                // Zone d'authentification
                _buildAuthSection()
                    .animate()
                    .fadeIn(duration: 600.ms, delay: 300.ms)
                    .scale(begin: const Offset(0.9, 0.9)),
                const Spacer(flex: 1),
                // Boutons d'action
                _buildActionButtons()
                    .animate()
                    .fadeIn(duration: 600.ms, delay: 500.ms),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String userName) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(51),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Icon(
            Icons.shield_rounded,
            size: 50,
            color: ThemeProvider.primaryColor,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'PassFort',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Bonjour, $userName',
          style: TextStyle(
            fontSize: 18,
            color: Colors.white.withAlpha(230),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Authentifiez-vous pour continuer',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withAlpha(179),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthSection() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(26),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withAlpha(51),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icône d'empreinte animée
          GestureDetector(
            onTap: _isAuthenticating ? null : _authenticate,
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _isAuthenticating ? 1.0 : _pulseAnimation.value,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: _errorMessage != null
                          ? Colors.red.withAlpha(51)
                          : Colors.white.withAlpha(51),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _errorMessage != null
                            ? Colors.red.withAlpha(128)
                            : Colors.white.withAlpha(128),
                        width: 3,
                      ),
                    ),
                    child: _isAuthenticating
                        ? const Padding(
                            padding: EdgeInsets.all(25),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          )
                        : Icon(
                            _errorMessage != null
                                ? Icons.error_outline
                                : Icons.fingerprint,
                            size: 60,
                            color: _errorMessage != null
                                ? Colors.red.shade300
                                : Colors.white,
                          ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          // Texte d'instruction ou d'erreur
          if (_errorMessage != null) ...[
            Text(
              _errorMessage!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.red.shade200,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _authenticate,
              child: const Text(
                'Reessayer',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ] else ...[
            Text(
              _isAuthenticating
                  ? 'Verification en cours...'
                  : 'Touchez pour vous authentifier',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withAlpha(204),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Empreinte digitale ou Face ID',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withAlpha(153),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Bouton principal
        if (!_isAuthenticating)
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _authenticate,
              icon: const Icon(Icons.fingerprint, size: 24),
              label: const Text(
                'S\'authentifier',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: ThemeProvider.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
              ),
            ),
          ),
        const SizedBox(height: 16),
        // Bouton de déconnexion
        TextButton.icon(
          onPressed: _logout,
          icon: Icon(
            Icons.logout_rounded,
            color: Colors.white.withAlpha(179),
            size: 20,
          ),
          label: Text(
            'Utiliser un autre compte',
            style: TextStyle(
              color: Colors.white.withAlpha(179),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
