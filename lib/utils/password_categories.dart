import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

class PasswordCategory {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  const PasswordCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });
}

class PasswordCategories {
  static const List<PasswordCategory> all = [
    PasswordCategory(
      id: 'login',
      label: 'Connexion',
      icon: Iconsax.global,
      color: Color(0xFF4285F4),
    ),
    PasswordCategory(
      id: 'social',
      label: 'Réseaux sociaux',
      icon: Iconsax.people,
      color: Color(0xFF1877F2),
    ),
    PasswordCategory(
      id: 'email',
      label: 'Email',
      icon: Iconsax.sms,
      color: Color(0xFFEA4335),
    ),
    PasswordCategory(
      id: 'bank',
      label: 'Banque',
      icon: Iconsax.bank,
      color: Color(0xFF2E7D32),
    ),
    PasswordCategory(
      id: 'card',
      label: 'Carte bancaire',
      icon: Iconsax.card,
      color: Color(0xFFFF6F00),
    ),
    PasswordCategory(
      id: 'work',
      label: 'Travail',
      icon: Iconsax.briefcase,
      color: Color(0xFF5E35B1),
    ),
    PasswordCategory(
      id: 'app',
      label: 'Application',
      icon: Iconsax.element_4,
      color: Color(0xFF00897B),
    ),
    PasswordCategory(
      id: 'wifi',
      label: 'WiFi',
      icon: Iconsax.wifi,
      color: Color(0xFF039BE5),
    ),
    PasswordCategory(
      id: 'identity',
      label: 'Identité',
      icon: Iconsax.personalcard,
      color: Color(0xFF8D6E63),
    ),
    PasswordCategory(
      id: 'note',
      label: 'Note sécurisée',
      icon: Iconsax.note_2,
      color: Color(0xFFF4511E),
    ),
    PasswordCategory(
      id: 'shopping',
      label: 'Shopping',
      icon: Iconsax.bag_2,
      color: Color(0xFFD81B60),
    ),
    PasswordCategory(
      id: 'other',
      label: 'Autre',
      icon: Iconsax.more_circle,
      color: Color(0xFF757575),
    ),
  ];

  static PasswordCategory getById(String? id) {
    if (id == null) return all.first;
    try {
      return all.firstWhere((c) => c.id == id);
    } catch (_) {
      return all.first;
    }
  }

  static const PasswordCategory allCategory = PasswordCategory(
    id: 'all',
    label: 'Toutes',
    icon: Iconsax.category,
    color: Color(0xFF8A0D1E),
  );
}
