// GuardID — Widget ThreatScore
// Auteur : KEITA Abdou Karim
//
// Badge compact affichant le niveau de danger d'un mot de passe.
// 3 niveaux : SÛR (vert) / ATTENTION (orange) / DANGER (rouge)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/threat_provider.dart';
import '../models/password_entry.dart';
import '../services/hibp_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Badge compact (utilisé dans password_card)
// ─────────────────────────────────────────────────────────────────────────────
class ThreatBadge extends StatefulWidget {
  final PasswordEntry entry;

  const ThreatBadge({super.key, required this.entry});

  @override
  State<ThreatBadge> createState() => _ThreatBadgeState();
}

class _ThreatBadgeState extends State<ThreatBadge> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ThreatProvider>();
      if (provider.getScore(widget.entry.id) == null) {
        provider.analyzeEntry(widget.entry);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThreatProvider>(
      builder: (context, provider, _) {
        final score = provider.getScore(widget.entry.id);
        final loading = provider.isLoading(widget.entry.id);

        if (loading || score == null) {
          return _LoadingBadge();
        }
        return _ScoreBadge(score: score);
      },
    );
  }
}

class _LoadingBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.withAlpha(30),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 8,
            height: 8,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '…',
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final ThreatScore score;
  const _ScoreBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (score.level) {
      ThreatLevel.safe => ('SÛR', const Color(0xFF2E7D32), Icons.shield),
      ThreatLevel.warning =>
        ('ATTENTION', const Color(0xFFF9A825), Icons.warning_amber_rounded),
      ThreatLevel.danger =>
        ('DANGER', const Color(0xFFC62828), Icons.dangerous_outlined),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha(60), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Carte détaillée (utilisée dans l'écran de détail / Identity Map)
// ─────────────────────────────────────────────────────────────────────────────
class ThreatScoreCard extends StatelessWidget {
  final PasswordEntry entry;

  const ThreatScoreCard({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<ThreatProvider>(
      builder: (context, provider, _) {
        final score = provider.getScore(entry.id);
        final loading = provider.isLoading(entry.id);

        if (loading || score == null || !score.isLoaded) {
          return _buildLoadingCard(isDark);
        }

        final (label, color, bgColor) = switch (score.level) {
          ThreatLevel.safe => (
              'SÛR',
              const Color(0xFF2E7D32),
              const Color(0xFFE8F5E9),
            ),
          ThreatLevel.warning => (
              'ATTENTION',
              const Color(0xFFF9A825),
              const Color(0xFFFFF8E1),
            ),
          ThreatLevel.danger => (
              'DANGER',
              const Color(0xFFC62828),
              const Color(0xFFFFEBEE),
            ),
        };

        final cardBg = isDark ? color.withAlpha(25) : bgColor;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withAlpha(80), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withAlpha(30),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.security, color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Threat Score',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Barre de progression
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: score.score / 100,
                  backgroundColor: color.withAlpha(25),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),

              // Score + message
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Score : ${score.score}/100',
                    style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (score.hibpCount > 0)
                    Text(
                      '${HibpService.formatCount(score.hibpCount)} fuites HIBP',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.red.shade400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                score.message,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildLoadingCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : Colors.grey.withAlpha(15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withAlpha(40)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(
            'Analyse de sécurité en cours…',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
