import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../models/password_entry.dart';
import '../providers/password_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/password_categories.dart';
// GuardID — Réputation des sites (KEITA Abdou Karim)
import '../services/hibp_service.dart';

// =============================================
// Configuration des champs par catégorie
// =============================================
class _FieldConfig {
  final String siteLabel;
  final String siteHint;
  final IconData siteIcon;
  final bool showUsernameField;
  final String usernameLabel;
  final String usernameHint;
  final IconData usernameIcon;
  final TextInputType usernameKeyboard;
  final String passwordLabel;
  final bool passwordObscure;
  final bool passwordMultiline;

  const _FieldConfig({
    required this.siteLabel,
    required this.siteHint,
    required this.siteIcon,
    this.showUsernameField = true,
    this.usernameLabel = '',
    this.usernameHint = '',
    this.usernameIcon = Iconsax.profile_circle,
    this.usernameKeyboard = TextInputType.text,
    required this.passwordLabel,
    this.passwordObscure = true,
    this.passwordMultiline = false,
  });
}

// =============================================
// Écran d'ajout de mot de passe
// =============================================
class AddPasswordScreen extends StatefulWidget {
  final PasswordCategory? initialCategory;
  final PasswordEntry? existingEntry; // null = création, non-null = édition

  const AddPasswordScreen({super.key, this.initialCategory, this.existingEntry});

  @override
  State<AddPasswordScreen> createState() => _AddPasswordScreenState();
}

class _AddPasswordScreenState extends State<AddPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _siteController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _notesController = TextEditingController();
  bool _obscurePassword = true;
  PasswordCategory? _selectedCategory;

  // GuardID — Réputation du site (KEITA Abdou Karim)
  List<SiteBreach> _siteBreaches = [];
  bool _checkingBreaches = false;
  Timer? _debounceTimer;

  bool get _isEditMode => widget.existingEntry != null;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;

    // Mode édition : pré-remplir tous les champs avec les données existantes
    if (widget.existingEntry != null) {
      final e = widget.existingEntry!;
      _siteController.text = e.site;
      _usernameController.text = e.username;
      _passwordController.text = e.password;
      _selectedCategory = PasswordCategories.getById(e.category);
      _obscurePassword = false; // Mot de passe visible en mode édition
    }

    // GuardID — Réputation : écouter les changements du champ site
    _siteController.addListener(_onSiteChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _siteController.removeListener(_onSiteChanged);
    _siteController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // GuardID — Débounce 800 ms puis vérifie HIBP (KEITA Abdou Karim)
  void _onSiteChanged() {
    _debounceTimer?.cancel();
    final site = _siteController.text.trim();
    if (site.length < 3) {
      if (_siteBreaches.isNotEmpty || _checkingBreaches) {
        setState(() {
          _siteBreaches = [];
          _checkingBreaches = false;
        });
      }
      return;
    }
    setState(() => _checkingBreaches = true);
    _debounceTimer = Timer(const Duration(milliseconds: 800), () async {
      final breaches = await HibpService.checkSiteBreaches(site);
      if (mounted) {
        setState(() {
          _siteBreaches = breaches;
          _checkingBreaches = false;
        });
      }
    });
  }

  /// Retourne la config des champs selon la catégorie sélectionnée
  _FieldConfig get _fieldConfig {
    switch (_selectedCategory?.id) {
      case 'login':
        return const _FieldConfig(
          siteLabel: 'Nom du site ou service',
          siteHint: 'ex: Google, Facebook, Twitter...',
          siteIcon: Iconsax.global_search,
          usernameLabel: 'Identifiant / Email',
          usernameHint: 'ex: utilisateur@exemple.com',
          usernameIcon: Iconsax.profile_circle,
          usernameKeyboard: TextInputType.emailAddress,
          passwordLabel: 'Mot de passe',
        );
      case 'social':
        return const _FieldConfig(
          siteLabel: 'Plateforme',
          siteHint: 'ex: Facebook, Instagram, TikTok...',
          siteIcon: Iconsax.people,
          usernameLabel: "Nom d'utilisateur",
          usernameHint: 'ex: @monpseudo',
          usernameIcon: Iconsax.profile_circle,
          passwordLabel: 'Mot de passe',
        );
      case 'email':
        return const _FieldConfig(
          siteLabel: 'Fournisseur email',
          siteHint: 'ex: Gmail, Outlook, Yahoo...',
          siteIcon: Iconsax.sms,
          usernameLabel: 'Adresse email',
          usernameHint: 'ex: exemple@gmail.com',
          usernameIcon: Iconsax.sms,
          usernameKeyboard: TextInputType.emailAddress,
          passwordLabel: 'Mot de passe',
        );
      case 'bank':
        return const _FieldConfig(
          siteLabel: 'Nom de la banque',
          siteHint: 'ex: BNP, Société Générale, CIH...',
          siteIcon: Iconsax.bank,
          usernameLabel: 'Titulaire du compte',
          usernameHint: 'ex: Jean Dupont',
          usernameIcon: Iconsax.personalcard,
          passwordLabel: 'Code secret / PIN',
        );
      case 'card':
        return const _FieldConfig(
          siteLabel: 'Nom de la carte / Banque',
          siteHint: 'ex: Visa BNP, Mastercard CIC...',
          siteIcon: Iconsax.card,
          usernameLabel: 'Numéro de carte',
          usernameHint: 'ex: 1234 5678 9012 3456',
          usernameIcon: Iconsax.card,
          usernameKeyboard: TextInputType.number,
          passwordLabel: 'Code PIN / CVV',
        );
      case 'work':
        return const _FieldConfig(
          siteLabel: 'Entreprise / Service',
          siteHint: 'ex: Microsoft 365, VPN entreprise...',
          siteIcon: Iconsax.briefcase,
          usernameLabel: 'Identifiant professionnel',
          usernameHint: 'ex: j.dupont@entreprise.com',
          usernameIcon: Iconsax.profile_circle,
          usernameKeyboard: TextInputType.emailAddress,
          passwordLabel: 'Mot de passe',
        );
      case 'app':
        return const _FieldConfig(
          siteLabel: "Nom de l'application",
          siteHint: 'ex: Netflix, Spotify, Adobe...',
          siteIcon: Iconsax.element_4,
          usernameLabel: 'Identifiant / Email',
          usernameHint: 'ex: utilisateur@exemple.com',
          usernameIcon: Iconsax.profile_circle,
          usernameKeyboard: TextInputType.emailAddress,
          passwordLabel: 'Mot de passe',
        );
      case 'wifi':
        return const _FieldConfig(
          siteLabel: 'Nom du réseau (SSID)',
          siteHint: 'ex: MonWifi_5G, Livebox-2F4A...',
          siteIcon: Iconsax.wifi,
          showUsernameField: false, // Pas d'identifiant pour WiFi
          passwordLabel: 'Mot de passe WiFi',
        );
      case 'identity':
        return const _FieldConfig(
          siteLabel: 'Type de document',
          siteHint: 'ex: Passeport, Carte nationale, Permis...',
          siteIcon: Iconsax.personalcard,
          usernameLabel: 'Nom complet',
          usernameHint: 'ex: Jean Dupont',
          usernameIcon: Iconsax.personalcard,
          passwordLabel: 'Numéro du document',
          passwordObscure: false, // Numéro visible par défaut
        );
      case 'note':
        return const _FieldConfig(
          siteLabel: 'Titre de la note',
          siteHint: 'ex: Codes importants, Infos confidentielles...',
          siteIcon: Iconsax.note_2,
          showUsernameField: false, // Pas d'identifiant pour une note
          passwordLabel: 'Contenu de la note',
          passwordObscure: false,
          passwordMultiline: true, // Texte long
        );
      case 'shopping':
        return const _FieldConfig(
          siteLabel: 'Boutique / Marketplace',
          siteHint: 'ex: Amazon, FNAC, Cdiscount...',
          siteIcon: Iconsax.bag_2,
          usernameLabel: 'Email du compte',
          usernameHint: 'ex: exemple@email.com',
          usernameIcon: Iconsax.sms,
          usernameKeyboard: TextInputType.emailAddress,
          passwordLabel: 'Mot de passe',
        );
      default: // 'other' et fallback
        return const _FieldConfig(
          siteLabel: 'Nom / Titre',
          siteHint: 'ex: Identifiant divers...',
          siteIcon: Iconsax.more_circle,
          usernameLabel: 'Identifiant / Référence',
          usernameHint: 'ex: utilisateur ou ID unique',
          usernameIcon: Iconsax.profile_circle,
          passwordLabel: 'Mot de passe / Code',
        );
    }
  }

  void _savePassword() {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Iconsax.warning_2, color: Colors.white),
              SizedBox(width: 10),
              Text('Veuillez choisir une catégorie'),
            ],
          ),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      _showCategoryPicker();
      return;
    }

    if (_formKey.currentState!.validate()) {
      final provider = Provider.of<PasswordProvider>(context, listen: false);
      final siteName = _siteController.text.trim();

      if (_isEditMode) {
        // ── Mode édition : mettre à jour l'entrée existante ──
        final updated = PasswordEntry(
          id: widget.existingEntry!.id,
          site: siteName,
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          createdAt: widget.existingEntry!.createdAt,
          category: _selectedCategory!.id,
          platform: widget.existingEntry!.platform,
        );
        provider.updatePassword(widget.existingEntry!.id, updated);
      } else {
        // ── Mode création : ajouter une nouvelle entrée ──
        final entry = PasswordEntry(
          id: const Uuid().v4(),
          site: siteName,
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          createdAt: DateTime.now(),
          category: _selectedCategory!.id,
        );
        provider.addPassword(entry);
      }

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Iconsax.tick_circle, color: Colors.white),
              const SizedBox(width: 10),
              Text(_isEditMode
                  ? '$siteName modifié !'
                  : '$siteName enregistré !'),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CategoryPickerSheet(
        selectedCategory: _selectedCategory,
        onSelect: (category) {
          setState(() {
            _selectedCategory = category;
            // Réinitialiser les champs si la catégorie change
            _siteController.clear();
            _usernameController.clear();
            _passwordController.clear();
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: ThemeProvider.primaryColor,
        foregroundColor: Colors.white,
        title: Text(
          _isEditMode ? 'Modifier' : 'Nouveau mot de passe',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Iconsax.close_circle, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _savePassword,
            child: Text(
              _isEditMode ? 'Modifier' : 'Enregistrer',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCategorySelector(isDark)
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.2, end: 0),
              const SizedBox(height: 24),
              _buildFormSection(isDark)
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 100.ms)
                  .slideY(begin: 0.2, end: 0),
              const SizedBox(height: 24),
              _buildSaveButton()
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 200.ms)
                  .slideY(begin: 0.2, end: 0),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // GuardID — Widget d'alerte fuites HIBP (KEITA Abdou Karim)
  Widget _buildBreachWarning(bool isDark) {
    final breach = _siteBreaches.first;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.withAlpha(isDark ? 30 : 18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Colors.red, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '⚠️ ${_siteBreaches.length} fuite${_siteBreaches.length > 1 ? 's' : ''} détectée${_siteBreaches.length > 1 ? 's' : ''} pour ce site',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${breach.title.isNotEmpty ? breach.title : breach.name}'
            '${breach.breachDate.isNotEmpty ? ' (${breach.breachDate.substring(0, 4)})' : ''}'
            ' — ${HibpService.formatCount(breach.pwnCount)} comptes exposés',
            style: TextStyle(fontSize: 12, color: Colors.red.shade300),
          ),
          if (breach.dataClasses.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Données exposées : ${breach.dataClasses.take(4).join(', ')}',
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.red.withAlpha(180)),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Conseil : utilisez un mot de passe unique et fort pour ce site.',
            style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white60 : Colors.black54),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1, end: 0);
  }

  Widget _buildCategorySelector(bool isDark) {
    final hasCategory = _selectedCategory != null;
    final borderColor = hasCategory
        ? _selectedCategory!.color.withAlpha(120)
        : Colors.grey.withAlpha(80);
    final shadowColor = hasCategory
        ? _selectedCategory!.color.withAlpha(40)
        : Colors.transparent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Catégorie',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: hasCategory
                    ? Colors.green.withAlpha(30)
                    : Colors.red.withAlpha(30),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                hasCategory ? 'Sélectionnée' : 'Requis',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: hasCategory ? Colors.green : Colors.red,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _showCategoryPicker,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: hasCategory ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: hasCategory
                ? _buildSelectedCategoryRow()
                : _buildPlaceholderRow(isDark),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedCategoryRow() {
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: _selectedCategory!.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _selectedCategory!.color.withAlpha(100),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(_selectedCategory!.icon, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Type de compte',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 4),
              Text(
                _selectedCategory!.label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _selectedCategory!.color.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Iconsax.arrow_right_3, color: _selectedCategory!.color),
        ),
      ],
    );
  }

  Widget _buildPlaceholderRow(bool isDark) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withAlpha(12)
                : Colors.grey.withAlpha(25),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.grey.withAlpha(60),
              width: 1.5,
            ),
          ),
          child: Icon(Iconsax.category, color: Colors.grey.shade400, size: 26),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aucune catégorie',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 4),
              Text(
                'Appuyez pour choisir',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Iconsax.arrow_right_3, color: Colors.grey.shade400),
        ),
      ],
    );
  }

  Widget _buildFormSection(bool isDark) {
    final accentColor = _selectedCategory?.color ?? ThemeProvider.primaryColor;
    final config = _fieldConfig;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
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
        children: [
          // Icône catégorie + label
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accentColor, accentColor.withAlpha(200)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withAlpha(100),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              _selectedCategory?.icon ?? Iconsax.lock_1,
              color: Colors.white,
              size: 36,
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _selectedCategory?.label ?? 'Choisissez une catégorie',
              key: ValueKey(_selectedCategory?.id),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Champ 1 : adaptatif (site/SSID/titre de note/type doc...)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: TextFormField(
              key: ValueKey('site_${_selectedCategory?.id}'),
              controller: _siteController,
              decoration: InputDecoration(
                labelText: config.siteLabel,
                hintText: config.siteHint,
                prefixIcon: Icon(config.siteIcon, color: accentColor),
                suffixIcon: _checkingBreaches
                    ? Padding(
                        padding: const EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: accentColor),
                        ),
                      )
                    : null,
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ce champ est requis';
                }
                return null;
              },
            ),
          ),
          // GuardID — Alerte réputation site (KEITA Abdou Karim)
          if (_siteBreaches.isNotEmpty) _buildBreachWarning(isDark),
          const SizedBox(height: 16),

          // Champ 2 : identifiant (masqué pour WiFi et Note)
          if (config.showUsernameField) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: TextFormField(
                key: ValueKey('user_${_selectedCategory?.id}'),
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: config.usernameLabel,
                  hintText: config.usernameHint,
                  prefixIcon: Icon(config.usernameIcon, color: accentColor),
                ),
                keyboardType: config.usernameKeyboard,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ce champ est requis';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Champ 3 : mot de passe / PIN / contenu note
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: TextFormField(
              key: ValueKey('pass_${_selectedCategory?.id}'),
              controller: _passwordController,
              obscureText: config.passwordObscure && _obscurePassword,
              maxLines: config.passwordMultiline ? 5 : 1,
              minLines: config.passwordMultiline ? 3 : 1,
              decoration: InputDecoration(
                labelText: config.passwordLabel,
                prefixIcon: Icon(
                  config.passwordMultiline
                      ? Iconsax.note_text
                      : Iconsax.lock_1,
                  color: accentColor,
                ),
                alignLabelWithHint: config.passwordMultiline,
                // Bouton visibilité seulement si le champ est obscur
                suffixIcon: config.passwordObscure
                    ? IconButton(
                        icon: Icon(
                          _obscurePassword ? Iconsax.eye : Iconsax.eye_slash,
                          color: Colors.grey,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      )
                    : null,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ce champ est requis';
                }
                return null;
              },
            ),
          ),

          // Champ Notes uniquement si la catégorie n'est PAS "note"
          if (_selectedCategory?.id != 'note') ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Notes (optionnel)',
                hintText: 'Informations supplémentaires...',
                prefixIcon: Icon(Iconsax.note_text, color: accentColor),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    final accentColor = _selectedCategory?.color ?? ThemeProvider.primaryColor;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _savePassword,
        icon: Icon(_isEditMode ? Iconsax.edit_2 : Iconsax.save_2, size: 22),
        label: Text(
          _isEditMode ? 'Modifier' : 'Enregistrer',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            letterSpacing: 0.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 6,
          shadowColor: accentColor.withAlpha(100),
        ),
      ),
    );
  }
}

// =============================================
// Sheet de sélection de catégorie (public — réutilisable)
// =============================================
class CategoryPickerSheet extends StatelessWidget {
  final PasswordCategory? selectedCategory;
  final ValueChanged<PasswordCategory> onSelect;

  const CategoryPickerSheet({
    super.key,
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withAlpha(80),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: ThemeProvider.primaryColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Iconsax.category,
                    color: ThemeProvider.primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Choisir une catégorie',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              itemCount: PasswordCategories.all.length,
              itemBuilder: (context, index) {
                final category = PasswordCategories.all[index];
                final isSelected = category.id == selectedCategory?.id;

                return GestureDetector(
                  onTap: () => onSelect(category),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? category.color.withAlpha(30)
                          : (isDark
                              ? Colors.white.withAlpha(8)
                              : Colors.grey.withAlpha(15)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? category.color
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: category.color,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: category.color.withAlpha(100),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            category.icon,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          category.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected ? category.color : null,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (isSelected) ...[
                          const SizedBox(height: 4),
                          Icon(
                            Iconsax.tick_circle5,
                            size: 16,
                            color: category.color,
                          ),
                        ],
                      ],
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(
                      duration: 300.ms,
                      delay: Duration(milliseconds: 30 * index),
                    );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
