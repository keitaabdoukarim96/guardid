import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import '../models/password_entry.dart';
import '../providers/password_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/platform_icons.dart';
import '../utils/password_categories.dart';
import '../screens/add_password_screen.dart';
// GuardID — ThreatScore (KEITA Abdou Karim)
import 'threat_score_widget.dart';

class PasswordCard extends StatefulWidget {
  final PasswordEntry entry;

  const PasswordCard({super.key, required this.entry});

  @override
  State<PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends State<PasswordCard>
    with SingleTickerProviderStateMixin {
  bool _isPasswordVisible = false;
  bool _copied = false;
  Timer? _autoHideTimer;

  late AnimationController _copyAnimController;
  late Animation<double> _copyAnimation;

  @override
  void initState() {
    super.initState();
    _copyAnimController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _copyAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _copyAnimController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    _copyAnimController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------
  // Copier le mot de passe
  // -------------------------------------------------------
  void _copyPassword() {
    Clipboard.setData(ClipboardData(text: widget.entry.password));
    _copyAnimController.forward().then((_) => _copyAnimController.reverse());
    setState(() => _copied = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Iconsax.tick_circle, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Mot de passe copié',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(16),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  // -------------------------------------------------------
  // Demander la vérification avant de révéler
  // -------------------------------------------------------
  void _requestReveal() {
    if (_isPasswordVisible) {
      // Masquer directement, sans vérification
      _autoHideTimer?.cancel();
      setState(() => _isPasswordVisible = false);
      return;
    }
    _showVerifyDialog();
  }

  void _showVerifyDialog() {
    final controller = TextEditingController();
    bool obscure = true;
    String? errorMsg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final accentColor = ThemeProvider.primaryColor;

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: Theme.of(ctx).cardColor,
            contentPadding: EdgeInsets.zero,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // En-tête
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(30),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Iconsax.lock_1,
                            color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Vérification requise',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Entrez votre mot de passe pour afficher\nle secret de "${widget.entry.site}"',
                        style: TextStyle(
                          color: Colors.white.withAlpha(200),
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                // Corps
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TextField(
                        controller: controller,
                        obscureText: obscure,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: 'Mot de passe du compte',
                          prefixIcon: Icon(Iconsax.lock_1,
                              color: accentColor, size: 20),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscure ? Iconsax.eye : Iconsax.eye_slash,
                              size: 20,
                              color: Colors.grey,
                            ),
                            onPressed: () =>
                                setStateDialog(() => obscure = !obscure),
                          ),
                          errorText: errorMsg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                side: BorderSide(
                                    color: isDark
                                        ? Colors.white24
                                        : Colors.grey.shade300),
                              ),
                              child: const Text('Annuler',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                final auth = Provider.of<AuthProvider>(
                                    context,
                                    listen: false);
                                if (auth.verifyPassword(controller.text)) {
                                  Navigator.pop(ctx);
                                  setState(
                                      () => _isPasswordVisible = true);
                                  // Auto-masquer après 30 secondes
                                  _autoHideTimer?.cancel();
                                  _autoHideTimer = Timer(
                                    const Duration(seconds: 30),
                                    () {
                                      if (mounted) {
                                        setState(() =>
                                            _isPasswordVisible = false);
                                      }
                                    },
                                  );
                                } else {
                                  setStateDialog(() => errorMsg =
                                      'Mot de passe incorrect');
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                elevation: 0,
                              ),
                              child: const Text('Confirmer',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // -------------------------------------------------------
  // Dialog de suppression
  // -------------------------------------------------------
  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(26),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Iconsax.trash, color: Colors.red, size: 22),
            ),
            const SizedBox(width: 12),
            const Text('Supprimer',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Text(
          'Supprimer le mot de passe pour\n"${widget.entry.site}" ?',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler',
                style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () {
              Provider.of<PasswordProvider>(context, listen: false)
                  .deletePassword(widget.entry.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Supprimer',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------
  // Build
  // -------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final platformData = PlatformIcons.getPlatformIcon(widget.entry.site);
    final platformColor = platformData['color'] as Color;
    final platformIcon = platformData['icon'] as IconData;
    final category = PasswordCategories.getById(widget.entry.category);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withAlpha(8)
              : Colors.black.withAlpha(6),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: platformColor.withAlpha(isDark ? 18 : 12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 8),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    AddPasswordScreen(existingEntry: widget.entry),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  );
                },
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Ligne principale ──────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icône plateforme (compact 44px)
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            platformColor,
                            platformColor.withAlpha(200),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: platformColor.withAlpha(80),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(platformIcon,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    // Nom + username + badge
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.entry.site,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Iconsax.profile_circle,
                                  size: 13,
                                  color: Colors.grey.shade500),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  widget.entry.username.isEmpty
                                      ? '—'
                                      : widget.entry.username,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              // Badge catégorie (inline, très compact)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: category.color.withAlpha(25),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(category.icon,
                                        size: 10, color: category.color),
                                    const SizedBox(width: 3),
                                    Text(
                                      category.label,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: category.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // GuardID — Threat Score badge (KEITA Abdou Karim)
                              const SizedBox(width: 6),
                              ThreatBadge(entry: widget.entry),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Bouton supprimer (discret)
                    InkWell(
                      onTap: _showDeleteDialog,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Iconsax.trash,
                          size: 18,
                          color: Colors.red.shade300,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // ── Zone mot de passe slim ────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withAlpha(7)
                        : Colors.grey.withAlpha(18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.grey.withAlpha(35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Iconsax.key,
                        size: 15,
                        color: ThemeProvider.primaryColor.withAlpha(160),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isPasswordVisible
                              ? widget.entry.password
                              : '•' *
                                  widget.entry.password.length
                                      .clamp(8, 14),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing:
                                _isPasswordVisible ? 0.8 : 2.5,
                            fontFamily:
                                _isPasswordVisible ? null : 'monospace',
                            color: _isPasswordVisible
                                ? null
                                : Colors.grey.shade400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Timer indicator si visible
                      if (_isPasswordVisible)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(30),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '30s',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.orange.shade400,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      // Bouton visibilité
                      _buildSmallButton(
                        icon: _isPasswordVisible
                            ? Iconsax.eye_slash
                            : Iconsax.eye,
                        onTap: _requestReveal,
                        isActive: _isPasswordVisible,
                      ),
                      const SizedBox(width: 4),
                      // Bouton copier
                      ScaleTransition(
                        scale: _copyAnimation,
                        child: _buildSmallButton(
                          icon: _copied
                              ? Iconsax.tick_circle
                              : Iconsax.copy,
                          onTap: _copyPassword,
                          isActive: _copied,
                          activeColor: Colors.green,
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
    );
  }

  Widget _buildSmallButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
    Color? activeColor,
  }) {
    final color = isActive
        ? (activeColor ?? ThemeProvider.primaryColor)
        : Colors.grey.shade400;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isActive ? color.withAlpha(20) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
