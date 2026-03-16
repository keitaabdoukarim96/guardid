// GuardID — Identity Map (Galaxie interactive)
// Auteur : KEITA Abdou Karim
//
// Affiche tous les comptes sous forme de graphe force-directed.
// Implémenté avec CustomPainter + InteractiveViewer (natif Flutter).
// Nœuds colorés par niveau de danger. Liens = mots de passe partagés.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../providers/password_provider.dart';
import '../providers/threat_provider.dart';
import '../providers/theme_provider.dart';
import '../models/password_entry.dart';
import '../widgets/threat_score_widget.dart';
import '../utils/platform_icons.dart';

// ─────────────────────────────────────────────────────────────────────────────
class IdentityMapScreen extends StatefulWidget {
  const IdentityMapScreen({super.key});

  @override
  State<IdentityMapScreen> createState() => _IdentityMapScreenState();
}

class _IdentityMapScreenState extends State<IdentityMapScreen>
    with TickerProviderStateMixin {
  late AnimationController _physicsController;
  List<_GraphNode> _nodes = [];
  List<_GraphEdge> _edges = [];
  String? _selectedNodeId;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _physicsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _physicsController.addListener(_stepPhysics);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _buildGraph();
  }

  @override
  void dispose() {
    _physicsController.dispose();
    super.dispose();
  }

  // ── Construction du graphe ────────────────────────────────────────────
  void _buildGraph() {
    final passwords =
        context.read<PasswordProvider>().passwords;
    if (passwords.isEmpty || _initialized) return;
    _initialized = true;

    final rng = math.Random(42);
    const cx = 400.0;
    const cy = 400.0;
    const radius = 280.0;

    _nodes = List.generate(passwords.length, (i) {
      final angle = (2 * math.pi / passwords.length) * i;
      return _GraphNode(
        id: passwords[i].id,
        entry: passwords[i],
        x: cx + radius * math.cos(angle) + rng.nextDouble() * 40 - 20,
        y: cy + radius * math.sin(angle) + rng.nextDouble() * 40 - 20,
        vx: 0,
        vy: 0,
      );
    });

    // Liens = mots de passe identiques
    _edges = [];
    for (int i = 0; i < passwords.length; i++) {
      for (int j = i + 1; j < passwords.length; j++) {
        if (passwords[i].password == passwords[j].password &&
            passwords[i].password.isNotEmpty) {
          _edges.add(_GraphEdge(
            sourceId: passwords[i].id,
            targetId: passwords[j].id,
          ));
        }
      }
    }
  }

  // ── Simulation force-directed simplifiée ─────────────────────────────
  void _stepPhysics() {
    if (_nodes.isEmpty) return;
    const repulsion = 3500.0;
    const attraction = 0.04;
    const damping = 0.85;
    const centerForce = 0.008;
    const cx = 400.0;
    const cy = 400.0;

    for (final node in _nodes) {
      // Répulsion entre noeuds
      for (final other in _nodes) {
        if (other.id == node.id) continue;
        final dx = node.x - other.x;
        final dy = node.y - other.y;
        final dist = math.sqrt(dx * dx + dy * dy).clamp(1.0, 500.0);
        final force = repulsion / (dist * dist);
        node.vx += force * dx / dist;
        node.vy += force * dy / dist;
      }
      // Force vers le centre
      node.vx += (cx - node.x) * centerForce;
      node.vy += (cy - node.y) * centerForce;
    }

    // Attraction sur les liens
    for (final edge in _edges) {
      final src = _nodes.firstWhere((n) => n.id == edge.sourceId,
          orElse: () => _nodes.first);
      final tgt = _nodes.firstWhere((n) => n.id == edge.targetId,
          orElse: () => _nodes.first);
      final dx = tgt.x - src.x;
      final dy = tgt.y - src.y;
      src.vx += dx * attraction;
      src.vy += dy * attraction;
      tgt.vx -= dx * attraction;
      tgt.vy -= dy * attraction;
    }

    // Mise à jour positions
    for (final node in _nodes) {
      node.vx *= damping;
      node.vy *= damping;
      node.x += node.vx;
      node.y += node.vy;
      node.x = node.x.clamp(40.0, 760.0);
      node.y = node.y.clamp(40.0, 760.0);
    }
  }

  // ── Couleur du nœud selon ThreatLevel ────────────────────────────────
  Color _nodeColor(String entryId) {
    final score = context.read<ThreatProvider>().getScore(entryId);
    if (score == null || !score.isLoaded) return Colors.grey.shade400;
    return switch (score.level) {
      ThreatLevel.safe => const Color(0xFF2E7D32),
      ThreatLevel.warning => const Color(0xFFF9A825),
      ThreatLevel.danger => const Color(0xFFC62828),
    };
  }

  // ── Tap sur un nœud ──────────────────────────────────────────────────
  void _onTapNode(String id) {
    setState(() => _selectedNodeId = id == _selectedNodeId ? null : id);
    if (_selectedNodeId != null) {
      final entry = _nodes
          .firstWhere((n) => n.id == _selectedNodeId)
          .entry;
      _showNodeDetail(entry);
    }
  }

  void _showNodeDetail(PasswordEntry entry) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _NodeDetailSheet(entry: entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final passwords = context.watch<PasswordProvider>().passwords;

    if (!_initialized && passwords.isNotEmpty) {
      _buildGraph();
    }

    return Scaffold(
      body: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: ThemeProvider.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Identity Map',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ThemeProvider.primaryColor,
                      const Color(0xFF5D0A15),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            child: passwords.isEmpty
                ? _buildEmptyState()
                : _buildMap(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(bool isDark) {
    return Column(
      children: [
        // Légende
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem(const Color(0xFF2E7D32), 'SÛR'),
              const SizedBox(width: 16),
              _legendItem(const Color(0xFFF9A825), 'ATTENTION'),
              const SizedBox(width: 16),
              _legendItem(const Color(0xFFC62828), 'DANGER'),
              const SizedBox(width: 16),
              Row(children: [
                Container(
                  width: 20,
                  height: 2,
                  color: Colors.orange.withAlpha(150),
                ),
                const SizedBox(width: 4),
                Text(
                  'Mot de passe partagé',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ]),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms),

        // Graphe
        Expanded(
          child: InteractiveViewer(
            boundaryMargin: const EdgeInsets.all(100),
            minScale: 0.3,
            maxScale: 3.0,
            child: AnimatedBuilder(
              animation: _physicsController,
              builder: (context, _) {
                return Consumer<ThreatProvider>(
                  builder: (context, threatProvider, _) {
                    return CustomPaint(
                      size: const Size(800, 800),
                      painter: _GraphPainter(
                        nodes: _nodes,
                        edges: _edges,
                        selectedId: _selectedNodeId,
                        getColor: _nodeColor,
                        isDark: Theme.of(context).brightness == Brightness.dark,
                      ),
                      child: SizedBox(
                        width: 800,
                        height: 800,
                        child: Stack(
                          children: _nodes.map((node) {
                            final color = _nodeColor(node.id);
                            final platformData =
                                PlatformIcons.getPlatformIcon(node.entry.site);
                            final icon =
                                platformData['icon'] as IconData;
                            final isSelected =
                                _selectedNodeId == node.id;
                            return Positioned(
                              left: node.x - 22,
                              top: node.y - 22,
                              child: GestureDetector(
                                onTap: () => _onTapNode(node.id),
                                child: AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 200),
                                  width: isSelected ? 52 : 44,
                                  height: isSelected ? 52 : 44,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : color.withAlpha(120),
                                      width: isSelected ? 3 : 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withAlpha(
                                            isSelected ? 120 : 60),
                                        blurRadius:
                                            isSelected ? 16 : 8,
                                        spreadRadius:
                                            isSelected ? 2 : 0,
                                      ),
                                    ],
                                  ),
                                  child: Icon(icon,
                                      color: Colors.white,
                                      size: isSelected ? 26 : 22),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),

        // Info
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Text(
            '${_nodes.length} compte${_nodes.length > 1 ? 's' : ''} · '
            '${_edges.length} lien${_edges.length > 1 ? 's' : ''} de mots de passe partagés · Appuyez sur un nœud',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bubble_chart_outlined,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Aucun compte enregistré',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade400),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez des comptes depuis le Coffre-fort\npour visualiser votre Identity Map.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
          ),
        ],
      ).animate().fadeIn(duration: 600.ms).scale(begin: const Offset(0.9, 0.9)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Painter des arêtes
// ─────────────────────────────────────────────────────────────────────────────
class _GraphPainter extends CustomPainter {
  final List<_GraphNode> nodes;
  final List<_GraphEdge> edges;
  final String? selectedId;
  final Color Function(String) getColor;
  final bool isDark;

  const _GraphPainter({
    required this.nodes,
    required this.edges,
    required this.selectedId,
    required this.getColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.orange.withAlpha(120);

    for (final edge in edges) {
      final src = nodes.firstWhere(
        (n) => n.id == edge.sourceId,
        orElse: () => nodes.first,
      );
      final tgt = nodes.firstWhere(
        (n) => n.id == edge.targetId,
        orElse: () => nodes.first,
      );

      // Ligne pointillée pour les liens partagés
      final path = Path()
        ..moveTo(src.x, src.y)
        ..lineTo(tgt.x, tgt.y);
      canvas.drawPath(
        _dashPath(path, dashLength: 6, spaceLength: 4),
        edgePaint,
      );
    }
  }

  Path _dashPath(Path source,
      {required double dashLength, required double spaceLength}) {
    final dest = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0;
      bool draw = true;
      while (distance < metric.length) {
        final len = draw ? dashLength : spaceLength;
        final end = (distance + len).clamp(0.0, metric.length);
        if (draw) {
          dest.addPath(
            metric.extractPath(distance, end),
            Offset.zero,
          );
        }
        distance = end;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant _GraphPainter old) =>
      old.nodes != nodes || old.selectedId != selectedId;
}

// ─────────────────────────────────────────────────────────────────────────────
// Modèles internes
// ─────────────────────────────────────────────────────────────────────────────
class _GraphNode {
  final String id;
  final PasswordEntry entry;
  double x, y, vx, vy;

  _GraphNode({
    required this.id,
    required this.entry,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });
}

class _GraphEdge {
  final String sourceId;
  final String targetId;
  const _GraphEdge({required this.sourceId, required this.targetId});
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet détail d'un nœud
// ─────────────────────────────────────────────────────────────────────────────
class _NodeDetailSheet extends StatelessWidget {
  final PasswordEntry entry;
  const _NodeDetailSheet({required this.entry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final platformData = PlatformIcons.getPlatformIcon(entry.site);
    final color = platformData['color'] as Color;
    final icon = platformData['icon'] as IconData;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.withAlpha(80),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [color, color.withAlpha(200)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.site,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    if (entry.username.isNotEmpty)
                      Text(entry.username,
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey.shade500)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // ThreatScoreCard
          ThreatScoreCard(entry: entry),
          const SizedBox(height: 16),
          // Infos
          _infoRow(
            context,
            isDark,
            icon: Iconsax.calendar_1,
            label: 'Enregistré le',
            value:
                '${entry.createdAt.day.toString().padLeft(2, '0')}/${entry.createdAt.month.toString().padLeft(2, '0')}/${entry.createdAt.year}',
          ),
          const SizedBox(height: 8),
          _infoRow(
            context,
            isDark,
            icon: Iconsax.category,
            label: 'Catégorie',
            value: entry.category ?? 'Autre',
          ),
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, bool isDark,
      {required IconData icon,
      required String label,
      required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withAlpha(7)
            : Colors.grey.withAlpha(15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: ThemeProvider.primaryColor),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
