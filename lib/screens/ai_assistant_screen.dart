// GuardID — Assistant IA (Anthropic claude-haiku)
// Auteur : KEITA Abdou Karim
//
// Chat sécurisé avec un assistant expert en cybersécurité.
// La clé API est stockée dans flutter_secure_storage.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';
import '../models/password_entry.dart';
import '../services/ai_service.dart';
import '../providers/password_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/password_categories.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final AiService _aiService = AiService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isSending = false;
  bool _hasApiKey = false;
  bool _checkingKey = true;

  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _checkApiKey();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkApiKey() async {
    final has = await _aiService.hasApiKey();
    if (mounted) {
      setState(() {
        _hasApiKey = has;
        _checkingKey = false;
      });
      if (has) _addWelcomeMessage();
    }
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      id: _uuid.v4(),
      content:
          '👋 Bonjour ! Je suis **GuardID Assistant**, votre expert en cybersécurité.\n\n'
          'Je peux vous aider à :\n'
          '• 🔍 Détecter les mots de passe en doublon\n'
          '• ⚠️ Alerter sur les comptes compromis\n'
          '• 🔐 Générer des mots de passe sécurisés\n'
          '• 💡 Répondre à vos questions de sécurité\n\n'
          'Comment puis-je vous aider ?',
      isUser: false,
      timestamp: DateTime.now(),
    ));
    setState(() {});
  }

  // ── Envoi d'un message ─────────────────────────────────────────────
  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _isSending) return;

    _inputController.clear();

    // Ajoute le message utilisateur
    final userMsg = ChatMessage(
      id: _uuid.v4(),
      content: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    // Indicateur de chargement
    final loadingMsg = ChatMessage(
      id: _uuid.v4(),
      content: '',
      isUser: false,
      timestamp: DateTime.now(),
      isLoading: true,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(loadingMsg);
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final passwords =
          context.read<PasswordProvider>().passwords;
      final systemPrompt = AiService.buildSystemPrompt(
        _buildAccountContext(passwords),
      );

      // Historique sans le message de chargement
      final history = _messages
          .where((m) => !m.isLoading && m.id != loadingMsg.id)
          .toList();

      final reply = await _aiService.sendMessage(
        userMessage: text,
        systemPrompt: systemPrompt,
        history: history,
      );

      if (mounted) {
        setState(() {
          _messages.remove(loadingMsg);
          _messages.add(ChatMessage(
            id: _uuid.v4(),
            content: reply,
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isSending = false;
        });
        _scrollToBottom();
      }
    } on AiServiceException catch (e) {
      if (mounted) {
        setState(() {
          _messages.remove(loadingMsg);
          _messages.add(ChatMessage(
            id: _uuid.v4(),
            content: '⚠️ ${e.message}',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isSending = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages.remove(loadingMsg);
          _messages.add(ChatMessage(
            id: _uuid.v4(),
            content: '⚠️ Erreur inattendue. Vérifiez votre connexion.',
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isSending = false;
        });
      }
    }
  }

  List<Map<String, String>> _buildAccountContext(
      List<PasswordEntry> passwords) {
    return passwords.map((p) {
      final cat = PasswordCategories.getById(p.category ?? 'other');
      return {'site': p.site, 'category': cat.label};
    }).toList();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Setup clé API ─────────────────────────────────────────────────
  void _showApiKeySetup() {
    final controller = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: EdgeInsets.zero,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ThemeProvider.primaryColor,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.key, color: Colors.white, size: 36),
                    SizedBox(height: 10),
                    Text(
                      'Clé API Anthropic',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Nécessaire pour l\'assistant IA',
                      style:
                          TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Entrez votre clé API depuis console.anthropic.com.\nElle sera stockée de façon chiffrée sur votre appareil.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: controller,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'sk-ant-...',
                        prefixIcon:
                            const Icon(Iconsax.key, size: 20),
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
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Annuler'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final key = controller.text.trim();
                              if (key.isEmpty || !key.startsWith('sk-')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                        'Clé invalide (doit commencer par sk-)'),
                                    backgroundColor: Colors.red,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    margin: const EdgeInsets.all(16),
                                  ),
                                );
                                return;
                              }
                              await _aiService.saveApiKey(key);
                              if (ctx.mounted) Navigator.pop(ctx);
                              setState(() => _hasApiKey = true);
                              _addWelcomeMessage();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ThemeProvider.primaryColor,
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
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          // AppBar custom
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              bottom: 12,
              left: 16,
              right: 16,
            ),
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
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.smart_toy_outlined,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GuardID Assistant',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Powered by Claude Haiku',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Iconsax.key, color: Colors.white),
                  tooltip: 'Configurer la clé API',
                  onPressed: _showApiKeySetup,
                ),
              ],
            ),
          ),

          // Corps
          Expanded(
            child: _checkingKey
                ? const Center(child: CircularProgressIndicator())
                : !_hasApiKey
                    ? _buildNoKeyState()
                    : _buildChat(isDark),
          ),

          // Zone de saisie
          if (_hasApiKey) _buildInputArea(isDark),
        ],
      ),
    );
  }

  Widget _buildChat(bool isDark) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        return _MessageBubble(message: msg, isDark: isDark);
      },
    );
  }

  Widget _buildInputArea(bool isDark) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 50 : 20),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: 'Posez votre question…',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                filled: true,
                fillColor: isDark
                    ? Colors.white.withAlpha(8)
                    : Colors.grey.withAlpha(18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: FloatingActionButton.small(
              onPressed: _isSending ? null : _sendMessage,
              backgroundColor: ThemeProvider.primaryColor,
              foregroundColor: Colors.white,
              elevation: 2,
              child: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoKeyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: ThemeProvider.primaryColor.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy_outlined,
                  size: 56, color: ThemeProvider.primaryColor),
            ),
            const SizedBox(height: 24),
            const Text(
              'Configuration requise',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Pour utiliser l\'assistant IA, vous devez configurer votre clé API Anthropic.\nElle sera stockée de façon sécurisée sur votre appareil.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _showApiKeySetup,
              icon: const Icon(Iconsax.key),
              label: const Text('Configurer ma clé API',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: ThemeProvider.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bulle de message
// ─────────────────────────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isDark;

  const _MessageBubble({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (message.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _aiAvatar(),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withAlpha(10)
                    : Colors.grey.withAlpha(20),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  3,
                  (i) => _LoadingDot(delay: Duration(milliseconds: i * 200)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            _aiAvatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? ThemeProvider.primaryColor
                    : (isDark
                        ? Colors.white.withAlpha(10)
                        : Colors.grey.withAlpha(20)),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
              ),
              child: Text(
                message.content,
                style: TextStyle(
                  fontSize: 14,
                  color: isUser
                      ? Colors.white
                      : (isDark ? Colors.white : Colors.black87),
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(
        begin: isUser ? 0.1 : -0.1, end: 0);
  }

  Widget _aiAvatar() {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ThemeProvider.primaryColor,
            const Color(0xFF5D0A15),
          ],
        ),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.smart_toy_outlined,
          color: Colors.white, size: 18),
    );
  }
}

// Points clignotants pour l'indicateur de chargement
class _LoadingDot extends StatefulWidget {
  final Duration delay;
  const _LoadingDot({required this.delay});

  @override
  State<_LoadingDot> createState() => _LoadingDotState();
}

class _LoadingDotState extends State<_LoadingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: FadeTransition(
        opacity: _anim,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey.shade500,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
