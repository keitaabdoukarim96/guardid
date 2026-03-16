import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math';
import '../providers/theme_provider.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen>
    with SingleTickerProviderStateMixin {
  String _generatedPassword = '';
  double _length = 16;
  bool _uppercase = true;
  bool _lowercase = true;
  bool _numbers = true;
  bool _symbols = true;
  bool _excludeAmbiguous = false;
  String _mode = 'complex'; // complex, passphrase, pin

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(_animController);
    _generatePassword();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _generatePassword() {
    _animController.forward().then((_) => _animController.reverse());

    if (_mode == 'pin') {
      setState(() {
        _generatedPassword = _generatePIN(_length.toInt());
      });
    } else if (_mode == 'passphrase') {
      setState(() {
        _generatedPassword = _generatePassphrase(4);
      });
    } else {
      setState(() {
        _generatedPassword = _generateComplexPassword();
      });
    }
  }

  String _generateComplexPassword() {
    String chars = '';
    if (_lowercase) chars += 'abcdefghijklmnopqrstuvwxyz';
    if (_uppercase) chars += 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    if (_numbers) chars += '0123456789';
    if (_symbols) chars += '!@#\$%^&*()_+-=[]{}|;:,.<>?';

    if (_excludeAmbiguous) {
      chars = chars.replaceAll(RegExp(r'[il1Lo0O]'), '');
    }

    if (chars.isEmpty) chars = 'abcdefghijklmnopqrstuvwxyz';

    final random = Random.secure();
    return List.generate(
      _length.toInt(),
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  String _generatePIN(int length) {
    final random = Random.secure();
    return List.generate(length, (_) => random.nextInt(10).toString()).join();
  }

  String _generatePassphrase(int wordCount) {
    final words = [
      'correct',
      'horse',
      'battery',
      'staple',
      'mountain',
      'river',
      'ocean',
      'forest',
      'sunset',
      'rainbow',
      'thunder',
      'lightning',
      'crystal',
      'diamond',
      'silver',
      'golden',
    ];
    final random = Random.secure();
    return List.generate(
      wordCount,
      (_) => words[random.nextInt(words.length)],
    ).join('-');
  }

  double _calculateEntropy() {
    int poolSize = 0;
    if (_lowercase) poolSize += 26;
    if (_uppercase) poolSize += 26;
    if (_numbers) poolSize += 10;
    if (_symbols) poolSize += 32;

    if (poolSize == 0) return 0;
    return _length * (log(poolSize) / log(2));
  }

  String _getStrengthLabel() {
    double entropy = _calculateEntropy();
    if (entropy < 40) return 'Faible';
    if (entropy < 60) return 'Moyen';
    if (entropy < 80) return 'Fort';
    return 'Très Fort';
  }

  Color _getStrengthColor() {
    double entropy = _calculateEntropy();
    if (entropy < 40) return Colors.red;
    if (entropy < 60) return Colors.orange;
    if (entropy < 80) return Colors.amber.shade600;
    return Colors.green;
  }

  double _getStrengthProgress() {
    double entropy = _calculateEntropy();
    return (entropy / 100).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: ThemeProvider.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Générateur',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              centerTitle: true,
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ThemeProvider.primaryColor,
                      ThemeProvider.primaryColor.withAlpha(200),
                      const Color(0xFF5D0A15),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -50,
                      right: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(20),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 60,
                      left: -30,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(15),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 80,
                      right: 30,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 40,
                        color: Colors.white.withAlpha(30),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mot de passe généré
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: _buildPasswordDisplay(isDark),
                  )
                      .animate()
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.2, end: 0),
                  const SizedBox(height: 24),

                  // Sélecteur de mode
                  _buildModeSelector(isDark)
                      .animate()
                      .fadeIn(duration: 400.ms, delay: 100.ms)
                      .slideY(begin: 0.2, end: 0),
                  const SizedBox(height: 20),

                  // Options selon le mode
                  if (_mode == 'complex' || _mode == 'pin')
                    _buildLengthSlider(isDark)
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 200.ms)
                        .slideY(begin: 0.2, end: 0),

                  if (_mode == 'complex') ...[
                    const SizedBox(height: 20),
                    _buildCharacterOptions(isDark)
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 300.ms)
                        .slideY(begin: 0.2, end: 0),
                  ],

                  if (_mode == 'complex') ...[
                    const SizedBox(height: 20),
                    _buildStrengthIndicator(isDark)
                        .animate()
                        .fadeIn(duration: 400.ms, delay: 400.ms)
                        .slideY(begin: 0.2, end: 0),
                  ],

                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordDisplay(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ThemeProvider.primaryColor.withAlpha(isDark ? 40 : 25),
            ThemeProvider.primaryColor.withAlpha(isDark ? 20 : 10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: ThemeProvider.primaryColor.withAlpha(isDark ? 80 : 50),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: ThemeProvider.primaryColor.withAlpha(isDark ? 40 : 30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Icône
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: ThemeProvider.primaryColor.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.key_rounded,
              size: 30,
              color: ThemeProvider.primaryColor,
            ),
          ),
          const SizedBox(height: 20),

          // Mot de passe
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withAlpha(30) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ThemeProvider.primaryColor.withAlpha(30),
              ),
            ),
            child: SelectableText(
              _generatedPassword,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                fontFamily: 'monospace',
                color: isDark ? Colors.white : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),

          // Boutons
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  icon: Icons.copy_rounded,
                  label: 'Copier',
                  color: ThemeProvider.primaryColor,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _generatedPassword));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: const [
                            Icon(Icons.check_circle, color: Colors.white),
                            SizedBox(width: 12),
                            Text(
                              'Mot de passe copié !',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.green.shade600,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  icon: Icons.refresh_rounded,
                  label: 'Générer',
                  color: ThemeProvider.secondaryColor,
                  onPressed: _generatePassword,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      label: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 4,
      ),
    );
  }

  Widget _buildModeSelector(bool isDark) {
    return _buildSection(
      title: 'Mode de génération',
      icon: Icons.tune_rounded,
      isDark: isDark,
      child: Row(
        children: [
          _buildModeChip('complex', 'Complexe', Icons.password_rounded),
          const SizedBox(width: 10),
          _buildModeChip('passphrase', 'Phrase', Icons.text_fields_rounded),
          const SizedBox(width: 10),
          _buildModeChip('pin', 'PIN', Icons.pin_rounded),
        ],
      ),
    );
  }

  Widget _buildModeChip(String mode, String label, IconData icon) {
    final isSelected = _mode == mode;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _mode = mode;
            if (_mode == 'pin' && (_length < 4 || _length > 12)) {
              _length = _length.clamp(4, 12);
            } else if (_mode == 'complex' && (_length < 6 || _length > 50)) {
              _length = _length.clamp(6, 50);
            } else if (_mode == 'passphrase') {
              _length = 20;
            }
            _generatePassword();
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? ThemeProvider.primaryColor
                : ThemeProvider.primaryColor.withAlpha(20),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? ThemeProvider.primaryColor
                  : ThemeProvider.primaryColor.withAlpha(50),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : ThemeProvider.primaryColor,
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : ThemeProvider.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLengthSlider(bool isDark) {
    return _buildSection(
      title: 'Longueur',
      icon: Icons.straighten_rounded,
      isDark: isDark,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: ThemeProvider.primaryColor.withAlpha(30),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${_length.toInt()} ${_mode == 'pin' ? 'chiffres' : 'caractères'}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: ThemeProvider.primaryColor,
          ),
        ),
      ),
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: ThemeProvider.primaryColor,
          inactiveTrackColor: ThemeProvider.primaryColor.withAlpha(40),
          thumbColor: ThemeProvider.primaryColor,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
          overlayColor: ThemeProvider.primaryColor.withAlpha(30),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
          trackHeight: 8,
        ),
        child: Slider(
          value: _length,
          min: _mode == 'pin' ? 4 : 6,
          max: _mode == 'pin' ? 12 : 50,
          divisions: _mode == 'pin' ? 8 : 44,
          onChanged: (value) {
            setState(() {
              _length = value;
              _generatePassword();
            });
          },
        ),
      ),
    );
  }

  Widget _buildCharacterOptions(bool isDark) {
    return _buildSection(
      title: 'Options de caractères',
      icon: Icons.abc_rounded,
      isDark: isDark,
      child: Column(
        children: [
          _buildOptionTile(
            title: 'Lettres majuscules',
            subtitle: 'A-Z',
            value: _uppercase,
            onChanged: (v) => setState(() {
              _uppercase = v;
              _generatePassword();
            }),
          ),
          _buildOptionTile(
            title: 'Lettres minuscules',
            subtitle: 'a-z',
            value: _lowercase,
            onChanged: (v) => setState(() {
              _lowercase = v;
              _generatePassword();
            }),
          ),
          _buildOptionTile(
            title: 'Chiffres',
            subtitle: '0-9',
            value: _numbers,
            onChanged: (v) => setState(() {
              _numbers = v;
              _generatePassword();
            }),
          ),
          _buildOptionTile(
            title: 'Symboles',
            subtitle: '!@#\$%^&*...',
            value: _symbols,
            onChanged: (v) => setState(() {
              _symbols = v;
              _generatePassword();
            }),
          ),
          _buildOptionTile(
            title: 'Exclure caractères ambigus',
            subtitle: 'i, l, 1, L, o, 0, O',
            value: _excludeAmbiguous,
            onChanged: (v) => setState(() {
              _excludeAmbiguous = v;
              _generatePassword();
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: ThemeProvider.primaryColor,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildStrengthIndicator(bool isDark) {
    return _buildSection(
      title: 'Force du mot de passe',
      icon: Icons.shield_rounded,
      isDark: isDark,
      child: Column(
        children: [
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _getStrengthProgress(),
              backgroundColor: isDark
                  ? Colors.white.withAlpha(20)
                  : Colors.grey.shade300,
              color: _getStrengthColor(),
              minHeight: 14,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getStrengthColor(),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getStrengthLabel(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _getStrengthColor(),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getStrengthColor().withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_calculateEntropy().toStringAsFixed(0)} bits',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _getStrengthColor(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required bool isDark,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 40 : 13),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ThemeProvider.primaryColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: ThemeProvider.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}
