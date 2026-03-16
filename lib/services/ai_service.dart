// GuardID — Service Assistant IA (Anthropic claude-haiku)
// Auteur : KEITA Abdou Karim
//
// La clé API est stockée via flutter_secure_storage.
// Elle n'est JAMAIS écrite en dur dans le code source.

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';

class AiService {
  static const String _apiBase = 'https://api.anthropic.com/v1/messages';
  static const String _model = 'claude-haiku-4-5-20251001';
  static const String _apiKeyStorageKey = 'guardid_anthropic_api_key';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // ── Gestion de la clé API ──────────────────────────────────────────────
  Future<String?> getApiKey() async =>
      _storage.read(key: _apiKeyStorageKey);

  Future<void> saveApiKey(String key) async =>
      _storage.write(key: _apiKeyStorageKey, value: key.trim());

  Future<void> deleteApiKey() async =>
      _storage.delete(key: _apiKeyStorageKey);

  Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key != null && key.isNotEmpty;
  }

  // ── Envoi d'un message ─────────────────────────────────────────────────
  Future<String> sendMessage({
    required String userMessage,
    required String systemPrompt,
    List<ChatMessage> history = const [],
  }) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw const AiServiceException('Clé API non configurée');
    }

    // Conversion de l'historique au format Anthropic
    final messages = <Map<String, String>>[];
    for (final msg in history) {
      if (!msg.isLoading) {
        messages.add({
          'role': msg.isUser ? 'user' : 'assistant',
          'content': msg.content,
        });
      }
    }
    messages.add({'role': 'user', 'content': userMessage});

    final body = json.encode({
      'model': _model,
      'max_tokens': 1024,
      'system': systemPrompt,
      'messages': messages,
    });

    try {
      final response = await http
          .post(
            Uri.parse(_apiBase),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': apiKey,
              'anthropic-version': '2023-06-01',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final content = data['content'] as List<dynamic>;
        return content.first['text'] as String;
      } else if (response.statusCode == 401) {
        throw const AiServiceException(
            'Clé API invalide. Vérifiez votre clé Anthropic.');
      } else if (response.statusCode == 429) {
        throw const AiServiceException(
            'Limite d\'utilisation atteinte. Réessayez dans un moment.');
      } else {
        throw AiServiceException('Erreur API : ${response.statusCode}');
      }
    } on AiServiceException {
      rethrow;
    } catch (e) {
      throw AiServiceException('Erreur réseau : $e');
    }
  }

  // ── Construit le prompt système avec le contexte des comptes ──────────
  static String buildSystemPrompt(List<Map<String, String>> accountContext) {
    final accountList = accountContext
        .map((a) => '- ${a['site']} (${a['category']})')
        .join('\n');

    return '''Tu es GuardID Assistant, un expert en cybersécurité intégré dans l'application de gestion de mots de passe GuardID.

Ton rôle :
1. Aider l'utilisateur à sécuriser ses comptes
2. Détecter les mots de passe en doublon et proposer des alternatives
3. Alerter sur les comptes compromis et suggérer des mesures correctives
4. Répondre aux questions de sécurité numérique en français

Comptes enregistrés de l'utilisateur (sans mots de passe) :
$accountList

Règles importantes :
- Réponds TOUJOURS en français
- Sois concis et actionnable
- Ne demande JAMAIS de mot de passe à l'utilisateur
- Propose des mots de passe générés de manière aléatoire si nécessaire
- Utilise des emojis avec modération pour rendre les réponses plus lisibles''';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class AiServiceException implements Exception {
  final String message;
  const AiServiceException(this.message);

  @override
  String toString() => message;
}
