import 'package:flutter/material.dart';

class PlatformIcons {
  static Map<String, dynamic> getPlatformIcon(String platformName) {
    final String normalizedPlatform = platformName.toLowerCase().trim();

    // Mapping des plateformes aux icônes Material
    final Map<String, IconData> platformIcons = {
      // Réseaux sociaux
      'facebook': Icons.facebook,
      'fb': Icons.facebook,
      'twitter': Icons.adaptive.share,
      'x': Icons.adaptive.share,
      'instagram': Icons.adaptive.share,
      'insta': Icons.adaptive.share,
      'linkedin': Icons.adaptive.share,
      'tiktok': Icons.adaptive.share,
      'snapchat': Icons.adaptive.share,
      'snap': Icons.adaptive.share,
      'whatsapp': Icons.adaptive.share,
      'telegram': Icons.adaptive.share,
      'discord': Icons.adaptive.share,
      'reddit': Icons.adaptive.share,
      'pinterest': Icons.adaptive.share,
      'youtube': Icons.adaptive.share,
      'github': Icons.adaptive.share,

      // Services email
      'gmail': Icons.mail,
      'outlook': Icons.mail,
      'yahoo': Icons.mail,
      'mail': Icons.mail,
      'email': Icons.mail,

      // Services de streaming
      'netflix': Icons.live_tv,
      'spotify': Icons.audiotrack,
      'disney+': Icons.live_tv,
      'disney': Icons.live_tv,
      'prime video': Icons.live_tv,
      'prime': Icons.live_tv,
      'hbo': Icons.live_tv,
      'hulu': Icons.live_tv,
      'apple tv': Icons.live_tv,
      'apple tv+': Icons.live_tv,

      // Services bancaires et paiement
      'paypal': Icons.account_balance_wallet,
      'bank': Icons.account_balance,
      'banque': Icons.account_balance,
      'visa': Icons.credit_card,
      'mastercard': Icons.credit_card,
      'amex': Icons.credit_card,
      'american express': Icons.credit_card,

      // Services cloud
      'google drive': Icons.cloud,
      'drive': Icons.cloud,
      'dropbox': Icons.cloud,
      'onedrive': Icons.cloud,
      'icloud': Icons.cloud,

      // Services de messagerie
      'messenger': Icons.message,
      'signal': Icons.message,
      'slack': Icons.message,

      // Services de communication
      'zoom': Icons.video_call,
      'skype': Icons.video_call,
      'teams': Icons.video_call,
      'meet': Icons.video_call,
    };

    // Couleurs associées aux plateformes
    final Map<String, Color> platformColors = {
      'facebook': const Color(0xFF1877F2),
      'twitter': const Color(0xFF1DA1F2),
      'x': const Color(0xFF000000),
      'instagram': const Color(0xFFE4405F),
      'linkedin': const Color(0xFF0A66C2),
      'whatsapp': const Color(0xFF25D366),
      'gmail': const Color(0xFFEA4335),
      'netflix': const Color(0xFFE50914),
      'spotify': const Color(0xFF1DB954),
      'paypal': const Color(0xFF003087),
      'github': const Color(0xFF333333),
    };

    // Recherche exacte
    if (platformIcons.containsKey(normalizedPlatform)) {
      return {
        'icon': platformIcons[normalizedPlatform]!,
        'color': platformColors[normalizedPlatform] ?? Colors.blue,
      };
    }

    // Recherche partielle
    for (final entry in platformIcons.entries) {
      if (normalizedPlatform.contains(entry.key) ||
          entry.key.contains(normalizedPlatform)) {
        return {
          'icon': entry.value,
          'color': platformColors[entry.key] ?? Colors.blue,
        };
      }
    }

    // Icône par défaut
    return {'icon': Icons.lock, 'color': Colors.blue};
  }
}
