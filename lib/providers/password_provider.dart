import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import '../models/password_entry.dart';

class PasswordProvider extends ChangeNotifier {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  List<PasswordEntry> _passwords = [];
  String? _currentUserId;

  List<PasswordEntry> get passwords => _passwords;

  // Clé de stockage propre à chaque utilisateur
  String get _storageKey =>
      _currentUserId != null ? 'passwords_$_currentUserId' : 'passwords';

  // Charger les mots de passe pour un utilisateur spécifique
  Future<void> loadPasswords({String? userId}) async {
    if (userId != null) {
      _currentUserId = userId;
    }
    String? data = await _storage.read(key: _storageKey);
    if (data != null) {
      List<dynamic> jsonData = json.decode(data);
      _passwords = jsonData.map((e) => PasswordEntry.fromJson(e)).toList();
    } else {
      _passwords = [];
    }
    notifyListeners();
  }

  // Vider les mots de passe lors de la déconnexion
  void clearPasswords() {
    _passwords = [];
    _currentUserId = null;
    notifyListeners();
  }

  Future<void> addPassword(PasswordEntry entry) async {
    _passwords.add(entry);
    await _savePasswords();
    notifyListeners();
  }

  Future<void> updatePassword(String id, PasswordEntry updatedEntry) async {
    int index = _passwords.indexWhere((e) => e.id == id);
    if (index != -1) {
      _passwords[index] = updatedEntry;
      await _savePasswords();
      notifyListeners();
    }
  }

  Future<void> deletePassword(String id) async {
    _passwords.removeWhere((e) => e.id == id);
    await _savePasswords();
    notifyListeners();
  }

  Future<void> _savePasswords() async {
    String jsonData = json.encode(_passwords.map((e) => e.toJson()).toList());
    await _storage.write(key: _storageKey, value: jsonData);
  }
}
