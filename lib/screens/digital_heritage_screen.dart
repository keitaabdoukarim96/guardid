// GuardID — Héritage Digital
// Auteur : KEITA Abdou Karim
//
// Permet de désigner une personne de confiance et de définir
// les comptes à transmettre en cas d'inactivité prolongée.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:email_validator/email_validator.dart';
import '../models/heritage_model.dart';
import '../models/password_entry.dart';
import '../providers/heritage_provider.dart';
import '../providers/password_provider.dart';
import '../providers/theme_provider.dart';
import '../services/heritage_service.dart';
import '../utils/platform_icons.dart';

class DigitalHeritageScreen extends StatefulWidget {
  const DigitalHeritageScreen({super.key});

  @override
  State<DigitalHeritageScreen> createState() =>
      _DigitalHeritageScreenState();
}

class _DigitalHeritageScreenState extends State<DigitalHeritageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  int _inactivityDays = 30;
  List<String> _selectedIds = [];
  bool _isEnabled = false;
  bool _isLoading = false;
  bool _hasSendgridKey = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final provider = context.read<HeritageProvider>();
    await provider.loadConfig();
    final hasSg =
        await provider.service.hasSendgridKey();

    if (mounted) {
      setState(() {
        _hasSendgridKey = hasSg;
        final cfg = provider.config;
        if (cfg != null) {
          _nameCtrl.text = cfg.trustedPersonName;
          _emailCtrl.text = cfg.trustedPersonEmail;
          _inactivityDays = cfg.inactivityDays;
          _selectedIds = List.from(cfg.selectedAccountIds);
          _isEnabled = cfg.isEnabled;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedIds.isEmpty) {
      _showSnack('Sélectionnez au moins un compte à transmettre.',
          isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final config = HeritageConfig(
      trustedPersonName: _nameCtrl.text.trim(),
      trustedPersonEmail: _emailCtrl.text.trim(),
      inactivityDays: _inactivityDays,
      selectedAccountIds: _selectedIds,
      isEnabled: _isEnabled,
    );

    await context.read<HeritageProvider>().saveConfig(config);
    setState(() => _isLoading = false);
    _showSnack('Configuration enregistrée !');
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Iconsax.warning_2 : Iconsax.tick_circle,
                color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text(msg),
          ],
        ),
        backgroundColor:
            isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Dialog clé SendGrid ───────────────────────────────────────────
  void _showSendgridSetup() {
    final ctrl = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24)),
          contentPadding: EdgeInsets.zero,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24)),
                ),
                child: const Column(children: [
                  Icon(Iconsax.sms, color: Colors.white, size: 32),
                  SizedBox(height: 8),
                  Text('Clé API SendGrid',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Pour l\'envoi automatique d\'emails',
                      style:
                          TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  TextField(
                    controller: ctrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'SG.xxxx...',
                      prefixIcon: const Icon(Iconsax.key, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                            obscure ? Iconsax.eye : Iconsax.eye_slash,
                            size: 20),
                        onPressed: () =>
                            setDialog(() => obscure = !obscure),
                      ),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14)),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final key = ctrl.text.trim();
                          if (key.isEmpty) return;
                          await context
                              .read<HeritageProvider>()
                              .service
                              .saveSendgridKey(key);
                          if (ctx.mounted) Navigator.pop(ctx);
                          setState(() => _hasSendgridKey = true);
                          _showSnack('Clé SendGrid enregistrée !');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        child: const Text('Enregistrer',
                            style:
                                TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ]),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Test d'envoi ──────────────────────────────────────────────────
  Future<void> _testSend() async {
    final cfg = context.read<HeritageProvider>().config;
    if (cfg == null) {
      _showSnack('Enregistrez la configuration d\'abord.', isError: true);
      return;
    }
    setState(() => _isLoading = true);
    final result = await context.read<HeritageProvider>().service
        .sendHeritageEmail(
          config: cfg,
          encryptedPayload: '[TEST — données chiffrées]',
          inactiveDays: cfg.inactivityDays,
        );
    setState(() => _isLoading = false);
    switch (result) {
      case HeritageEmailResult.success:
        _showSnack('Email de test envoyé à ${cfg.trustedPersonEmail} !');
      case HeritageEmailResult.noKey:
        _showSnack('Configurez votre clé SendGrid d\'abord.', isError: true);
      case HeritageEmailResult.failed:
        _showSnack('Échec de l\'envoi. Vérifiez votre clé SendGrid.',
            isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final passwords = context.watch<PasswordProvider>().passwords;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: ThemeProvider.primaryColor,
        foregroundColor: Colors.white,
        title: const Text(
          'Héritage Digital',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _save,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Enregistrer',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner explicatif
              _buildBanner(isDark)
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.2, end: 0),
              const SizedBox(height: 20),

              // Activation
              _buildActivationToggle(isDark)
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 50.ms),
              const SizedBox(height: 20),

              // Personne de confiance
              _buildSection(
                isDark,
                title: 'Personne de confiance',
                icon: Iconsax.people,
                iconColor: ThemeProvider.primaryColor,
                child: _buildTrustedPersonForm(),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
              const SizedBox(height: 20),

              // Délai d'inactivité
              _buildSection(
                isDark,
                title: 'Délai d\'inactivité',
                icon: Iconsax.timer_1,
                iconColor: Colors.orange,
                child: _buildDelaySelector(),
              ).animate().fadeIn(duration: 400.ms, delay: 150.ms),
              const SizedBox(height: 20),

              // Comptes à transmettre
              _buildSection(
                isDark,
                title: 'Comptes à transmettre',
                icon: Iconsax.lock,
                iconColor: Colors.blue,
                child: _buildAccountSelector(passwords, isDark),
              ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
              const SizedBox(height: 20),

              // SendGrid + test
              _buildSection(
                isDark,
                title: 'Service d\'email (SendGrid)',
                icon: Iconsax.sms,
                iconColor: Colors.deepPurple,
                child: _buildEmailServiceSection(isDark),
              ).animate().fadeIn(duration: 400.ms, delay: 250.ms),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ThemeProvider.primaryColor.withAlpha(isDark ? 40 : 20),
            ThemeProvider.primaryColor.withAlpha(isDark ? 20 : 10),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: ThemeProvider.primaryColor.withAlpha(60)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ThemeProvider.primaryColor.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.volunteer_activism,
                color: Color(0xFF8A0D1E), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Protégez vos proches',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'En cas d\'inactivité prolongée, vos comptes sélectionnés seront transmis chiffrés à votre personne de confiance.',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivationToggle(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isEnabled
              ? Colors.green.withAlpha(80)
              : Colors.grey.withAlpha(40),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (_isEnabled ? Colors.green : Colors.grey)
                  .withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _isEnabled ? Icons.shield : Icons.shield_outlined,
              color: _isEnabled ? Colors.green : Colors.grey,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Activer l\'héritage',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
                Text(
                  _isEnabled ? 'Protection activée' : 'Désactivé',
                  style: TextStyle(
                      fontSize: 13,
                      color: _isEnabled
                          ? Colors.green
                          : Colors.grey.shade500),
                ),
              ],
            ),
          ),
          Switch(
            value: _isEnabled,
            activeColor: Colors.green,
            onChanged: (v) => setState(() => _isEnabled = v),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustedPersonForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Nom complet',
            hintText: 'ex: Marie Martin',
            prefixIcon: Icon(Iconsax.profile_circle,
                color: ThemeProvider.primaryColor),
          ),
          validator: (v) =>
              (v == null || v.trim().length < 2) ? 'Minimum 2 caractères' : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Adresse email',
            hintText: 'ex: marie@exemple.com',
            prefixIcon: Icon(Iconsax.sms, color: ThemeProvider.primaryColor),
          ),
          validator: (v) => (v == null || !EmailValidator.validate(v))
              ? 'Email invalide'
              : null,
        ),
      ],
    );
  }

  Widget _buildDelaySelector() {
    const options = [30, 60, 90, 180];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: options.map((days) {
        final isSelected = _inactivityDays == days;
        return GestureDetector(
          onTap: () => setState(() => _inactivityDays = days),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? ThemeProvider.primaryColor
                  : Colors.grey.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? ThemeProvider.primaryColor
                    : Colors.grey.withAlpha(50),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '$days',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : null,
                  ),
                ),
                Text(
                  'jours',
                  style: TextStyle(
                    fontSize: 11,
                    color: isSelected ? Colors.white70 : Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAccountSelector(
      List<PasswordEntry> passwords, bool isDark) {
    if (passwords.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Aucun compte enregistré dans le coffre-fort.',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        ),
      );
    }
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_selectedIds.length}/${passwords.length} sélectionné(s)',
              style: TextStyle(
                  fontSize: 12, color: Colors.grey.shade500),
            ),
            TextButton(
              onPressed: () => setState(() {
                if (_selectedIds.length == passwords.length) {
                  _selectedIds.clear();
                } else {
                  _selectedIds = passwords.map((p) => p.id).toList();
                }
              }),
              child: Text(
                _selectedIds.length == passwords.length
                    ? 'Tout désélectionner'
                    : 'Tout sélectionner',
                style: TextStyle(
                    color: ThemeProvider.primaryColor, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...passwords.map((p) {
          final isSelected = _selectedIds.contains(p.id);
          final platformData = PlatformIcons.getPlatformIcon(p.site);
          final color = platformData['color'] as Color;
          final icon = platformData['icon'] as IconData;

          return GestureDetector(
            onTap: () => setState(() {
              if (isSelected) {
                _selectedIds.remove(p.id);
              } else {
                _selectedIds.add(p.id);
              }
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? ThemeProvider.primaryColor.withAlpha(15)
                    : (isDark
                        ? Colors.white.withAlpha(6)
                        : Colors.grey.withAlpha(12)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? ThemeProvider.primaryColor.withAlpha(80)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withAlpha(220),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.site,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        if (p.username.isNotEmpty)
                          Text(p.username,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                  Checkbox(
                    value: isSelected,
                    onChanged: (v) => setState(() {
                      if (v == true) {
                        _selectedIds.add(p.id);
                      } else {
                        _selectedIds.remove(p.id);
                      }
                    }),
                    activeColor: ThemeProvider.primaryColor,
                    checkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEmailServiceSection(bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (_hasSendgridKey ? Colors.green : Colors.orange)
                    .withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _hasSendgridKey
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_rounded,
                color: _hasSendgridKey ? Colors.green : Colors.orange,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _hasSendgridKey
                        ? 'Clé API configurée'
                        : 'Clé API non configurée',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  Text(
                    _hasSendgridKey
                        ? 'L\'envoi automatique est prêt'
                        : 'Nécessaire pour l\'envoi automatique',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _showSendgridSetup,
              child: Text(
                _hasSendgridKey ? 'Modifier' : 'Configurer',
                style: TextStyle(
                    color: ThemeProvider.primaryColor, fontSize: 13),
              ),
            ),
          ],
        ),
        if (_hasSendgridKey) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _testSend,
              icon: const Icon(Iconsax.send_2, size: 18),
              label: const Text('Envoyer un email de test'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.deepPurple,
                side: const BorderSide(color: Colors.deepPurple),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSection(
    bool isDark, {
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 40 : 12),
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
                  color: iconColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
