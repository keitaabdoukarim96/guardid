// GuardID — Provider Threat Score
// Auteur : KEITA Abdou Karim
//
// Calcule le score de danger pour chaque entrée de mot de passe.
// Score composite : HIBP + ancienneté + complexité

import 'package:flutter/foundation.dart';
import '../models/password_entry.dart';
import '../services/hibp_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
enum ThreatLevel { safe, warning, danger }

class ThreatScore {
  final int score; // 0–100
  final ThreatLevel level;
  final int hibpCount;
  final String message;
  final bool isLoaded;

  const ThreatScore({
    required this.score,
    required this.level,
    required this.hibpCount,
    required this.message,
    this.isLoaded = false,
  });

  static const ThreatScore loading = ThreatScore(
    score: 0,
    level: ThreatLevel.safe,
    hibpCount: 0,
    message: 'Analyse en cours…',
    isLoaded: false,
  );

  static const ThreatScore unavailable = ThreatScore(
    score: 0,
    level: ThreatLevel.safe,
    hibpCount: 0,
    message: 'Analyse indisponible',
    isLoaded: true,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
class ThreatProvider extends ChangeNotifier {
  final Map<String, ThreatScore> _scores = {};
  final Set<String> _inProgress = {};

  ThreatScore? getScore(String entryId) => _scores[entryId];
  bool isLoading(String entryId) => _inProgress.contains(entryId);

  // ── Lance l'analyse d'une entrée ────────────────────────────────────
  Future<void> analyzeEntry(PasswordEntry entry) async {
    if (_inProgress.contains(entry.id)) return;
    _inProgress.add(entry.id);
    notifyListeners();

    try {
      final hibpCount = await HibpService.checkPassword(entry.password);
      final ageDays = DateTime.now().difference(entry.createdAt).inDays;
      final complexityScore = _computeComplexity(entry.password);

      int score = 0;
      final reasons = <String>[];

      // 1. HIBP — poids max 50
      if (hibpCount > 0) {
        score += hibpCount > 100 ? 50 : 35;
        reasons.add(
            'Compromis ${HibpService.formatCount(hibpCount)} fois dans des fuites');
      }

      // 2. Ancienneté — poids max 25
      if (ageDays > 365) {
        score += 25;
        reasons.add('Non modifié depuis plus d\'un an');
      } else if (ageDays > 180) {
        score += 15;
        reasons.add('Non modifié depuis 6 mois');
      } else if (ageDays > 90) {
        score += 5;
      }

      // 3. Complexité — poids max 25
      if (complexityScore < 25) {
        score += 25;
        reasons.add('Mot de passe trop simple');
      } else if (complexityScore < 50) {
        score += 12;
        reasons.add('Complexité insuffisante');
      }

      score = score.clamp(0, 100);

      final level = score <= 30
          ? ThreatLevel.safe
          : score <= 65
              ? ThreatLevel.warning
              : ThreatLevel.danger;

      final message = reasons.isNotEmpty
          ? reasons.first
          : score == 0
              ? 'Aucune menace détectée'
              : 'Analyse terminée';

      _scores[entry.id] = ThreatScore(
        score: score,
        level: level,
        hibpCount: hibpCount,
        message: message,
        isLoaded: true,
      );
    } catch (_) {
      _scores[entry.id] = ThreatScore.unavailable;
    }

    _inProgress.remove(entry.id);
    notifyListeners();
  }

  // ── Analyse plusieurs entrées en parallèle ───────────────────────────
  Future<void> analyzeAll(List<PasswordEntry> entries) async {
    await Future.wait(entries.map(analyzeEntry));
  }

  void clearAll() {
    _scores.clear();
    _inProgress.clear();
    notifyListeners();
  }

  // ── Complexité 0–100 ────────────────────────────────────────────────
  static int _computeComplexity(String password) {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 16) {
      score += 30;
    } else if (password.length >= 12) {
      score += 20;
    } else if (password.length >= 8) {
      score += 10;
    }
    if (password.contains(RegExp(r'[A-Z]'))) score += 15;
    if (password.contains(RegExp(r'[a-z]'))) score += 15;
    if (password.contains(RegExp(r'[0-9]'))) score += 20;
    if (password.contains(RegExp(r'[^A-Za-z0-9]'))) score += 20;
    return score.clamp(0, 100);
  }

  // ── Expose la complexité pour usage externe ──────────────────────────
  static int computeComplexity(String password) =>
      _computeComplexity(password);
}
