// GuardID — Service Héritage Digital
// Auteur : KEITA Abdou Karim
//
// Gère la configuration de l'héritage, le suivi d'activité
// et l'envoi d'email via SendGrid.

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../models/heritage_model.dart';

class HeritageService {
  static const String _configKey = 'guardid_heritage_config';
  static const String _lastActivityKey = 'guardid_last_activity';
  static const String _sendgridKeyKey = 'guardid_sendgrid_key';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // ── Config ───────────────────────────────────────────────────────────
  Future<HeritageConfig?> loadConfig() async {
    final data = await _storage.read(key: _configKey);
    if (data != null) {
      return HeritageConfig.fromJson(
          json.decode(data) as Map<String, dynamic>);
    }
    return null;
  }

  Future<void> saveConfig(HeritageConfig config) async {
    await _storage.write(
        key: _configKey, value: json.encode(config.toJson()));
  }

  // ── Activité ─────────────────────────────────────────────────────────
  Future<void> updateLastActivity() async {
    await _storage.write(
        key: _lastActivityKey, value: DateTime.now().toIso8601String());
  }

  Future<DateTime?> getLastActivity() async {
    final data = await _storage.read(key: _lastActivityKey);
    return data != null ? DateTime.tryParse(data) : null;
  }

  Future<bool> isInactivityThresholdReached() async {
    final config = await loadConfig();
    if (config == null || !config.isEnabled) return false;
    final last = await getLastActivity();
    if (last == null) return false;
    return DateTime.now().difference(last).inDays >= config.inactivityDays;
  }

  Future<int> daysSinceLastActivity() async {
    final last = await getLastActivity();
    if (last == null) return 0;
    return DateTime.now().difference(last).inDays;
  }

  // ── SendGrid ──────────────────────────────────────────────────────────
  Future<String?> getSendgridKey() async =>
      _storage.read(key: _sendgridKeyKey);

  Future<void> saveSendgridKey(String key) async =>
      _storage.write(key: _sendgridKeyKey, value: key.trim());

  Future<void> deleteSendgridKey() async =>
      _storage.delete(key: _sendgridKeyKey);

  Future<bool> hasSendgridKey() async {
    final key = await getSendgridKey();
    return key != null && key.isNotEmpty;
  }

  // ── Envoi de l'email d'héritage ───────────────────────────────────────
  Future<HeritageEmailResult> sendHeritageEmail({
    required HeritageConfig config,
    required String encryptedPayload,
    required int inactiveDays,
  }) async {
    final sgKey = await getSendgridKey();
    if (sgKey == null || sgKey.isEmpty) {
      return HeritageEmailResult.noKey;
    }

    try {
      final body = json.encode({
        'personalizations': [
          {
            'to': [
              {
                'email': config.trustedPersonEmail,
                'name': config.trustedPersonName,
              }
            ],
            'subject': '🔐 Héritage Digital GuardID — Transmission de compte',
          }
        ],
        'from': {
          'email': 'noreply@guardid.app',
          'name': 'GuardID',
        },
        'content': [
          {
            'type': 'text/html',
            'value': _buildEmailHtml(
              config: config,
              encryptedPayload: encryptedPayload,
              inactiveDays: inactiveDays,
            ),
          }
        ],
      });

      final response = await http
          .post(
            Uri.parse('https://api.sendgrid.com/v3/mail/send'),
            headers: {
              'Authorization': 'Bearer $sgKey',
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 202
          ? HeritageEmailResult.success
          : HeritageEmailResult.failed;
    } catch (_) {
      return HeritageEmailResult.failed;
    }
  }

  String _buildEmailHtml({
    required HeritageConfig config,
    required String encryptedPayload,
    required int inactiveDays,
  }) {
    return '''<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; background: #f5f5f5; padding: 24px;">
  <div style="max-width: 600px; margin: 0 auto; background: white; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 20px rgba(0,0,0,0.1);">
    <div style="background: #8A0D1E; padding: 32px; text-align: center;">
      <h1 style="color: white; margin: 0; font-size: 28px;">🔐 GuardID</h1>
      <p style="color: rgba(255,255,255,0.85); margin: 8px 0 0;">Héritage Digital</p>
    </div>
    <div style="padding: 32px;">
      <h2 style="color: #333;">Bonjour ${config.trustedPersonName},</h2>
      <p style="color: #555; line-height: 1.6;">
        Vous recevez ce message car vous avez été désigné(e) comme <strong>personne de confiance</strong>
        dans l'application GuardID.
      </p>
      <div style="background: #FFF3E0; border-left: 4px solid #FF9800; padding: 16px; border-radius: 8px; margin: 20px 0;">
        <strong>⚠️ Le titulaire du compte n'a pas été actif depuis $inactiveDays jours.</strong>
      </div>
      <p style="color: #555;">Les données suivantes sont chiffrées et vous ont été transmises conformément aux souhaits du titulaire :</p>
      <pre style="background: #f5f5f5; padding: 16px; border-radius: 8px; word-break: break-all; font-size: 12px; color: #333;">$encryptedPayload</pre>
      <p style="color: #888; font-size: 13px; margin-top: 24px;">
        Pour déchiffrer ces données, vous aurez besoin de l'application GuardID et de la clé de déchiffrement convenue avec le titulaire.
      </p>
    </div>
    <div style="background: #f5f5f5; padding: 16px; text-align: center;">
      <p style="color: #aaa; font-size: 12px; margin: 0;">GuardID — Développé par KEITA Abdou Karim</p>
    </div>
  </div>
</body>
</html>''';
  }
}

enum HeritageEmailResult { success, failed, noKey }
