// GuardID — Service Have I Been Pwned
// Auteur : KEITA Abdou Karim
//
// Utilise l'API HIBP avec k-anonymity :
//   - Le mot de passe n'est JAMAIS envoyé en clair.
//   - Seuls les 5 premiers caractères du hash SHA-1 sont transmis.

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class HibpService {
  static const String _pwndBase = 'https://api.pwnedpasswords.com';
  static const String _breachesUrl = 'https://haveibeenpwned.com/api/v3/breaches';

  // ─────────────────────────────────────────────────────────────────────────
  // Vérifie si un mot de passe figure dans les bases de données compromises.
  // Retourne le nombre d'occurrences (0 = sûr).
  // ─────────────────────────────────────────────────────────────────────────
  static Future<int> checkPassword(String password) async {
    if (password.isEmpty) return 0;
    try {
      final hash =
          sha1.convert(utf8.encode(password)).toString().toUpperCase();
      final prefix = hash.substring(0, 5);
      final suffix = hash.substring(5);

      final response = await http
          .get(
            Uri.parse('$_pwndBase/range/$prefix'),
            headers: {'Add-Padding': 'true'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        for (final line in response.body.split('\n')) {
          final parts = line.trim().split(':');
          if (parts.length == 2 && parts[0].toUpperCase() == suffix) {
            return int.tryParse(parts[1]) ?? 0;
          }
        }
        return 0;
      }
    } catch (_) {}
    return 0;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Vérifie si un site/domaine a déjà subi des fuites de données.
  // Retourne la liste des fuites correspondantes.
  // ─────────────────────────────────────────────────────────────────────────
  static Future<List<SiteBreach>> checkSiteBreaches(String siteName) async {
    if (siteName.trim().isEmpty) return [];
    try {
      final response = await http
          .get(
            Uri.parse(_breachesUrl),
            headers: {'User-Agent': 'GuardID-SecurityApp'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> allBreaches =
            json.decode(response.body) as List<dynamic>;

        // Normalise le nom du site pour la comparaison
        final query = siteName.toLowerCase().trim();
        final queryWords = query.split(RegExp(r'[\s\.\-_]+')).where((w) => w.length > 2).toList();

        final matches = <SiteBreach>[];
        for (final b in allBreaches) {
          final domain = (b['Domain'] as String? ?? '').toLowerCase();
          final name = (b['Name'] as String? ?? '').toLowerCase();
          final title = (b['Title'] as String? ?? '').toLowerCase();

          final isMatch = domain.contains(query) ||
              query.contains(domain.split('.').first) ||
              name.contains(query) ||
              title.contains(query) ||
              queryWords.any((w) => domain.contains(w) || name.contains(w));

          if (isMatch && domain.isNotEmpty) {
            matches.add(SiteBreach(
              name: b['Name'] as String? ?? '',
              title: b['Title'] as String? ?? '',
              domain: b['Domain'] as String? ?? '',
              breachDate: b['BreachDate'] as String? ?? '',
              pwnCount: b['PwnCount'] as int? ?? 0,
              dataClasses:
                  List<String>.from(b['DataClasses'] as List? ?? []),
            ));
          }
        }
        return matches;
      }
    } catch (_) {}
    return [];
  }

  // Formate un grand nombre (ex: 1 234 567 → "1.2M")
  static String formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(0)}k';
    }
    return count.toString();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Modèle léger pour une fuite de site
// ─────────────────────────────────────────────────────────────────────────────
class SiteBreach {
  final String name;
  final String title;
  final String domain;
  final String breachDate;
  final int pwnCount;
  final List<String> dataClasses;

  const SiteBreach({
    required this.name,
    required this.title,
    required this.domain,
    required this.breachDate,
    required this.pwnCount,
    required this.dataClasses,
  });
}
