import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/user_model.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
  loading,
  error,
}

class AuthProvider extends ChangeNotifier {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _currentUser;
  String? _errorMessage;
  bool _isFirstTime = true;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isFirstTime => _isFirstTime;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  AuthProvider() {
    _checkAuthStatus();
  }

  // Vérifier si l'utilisateur est déjà connecté
  Future<void> _checkAuthStatus() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      // Vérifier si c'est la première utilisation
      String? firstTimeFlag = await _storage.read(key: 'first_time');
      _isFirstTime = firstTimeFlag == null;

      // Vérifier si un utilisateur est connecté
      String? userData = await _storage.read(key: 'current_user');
      if (userData != null) {
        _currentUser = UserModel.fromJson(json.decode(userData));
        _status = AuthStatus.authenticated;
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Erreur lors de la vérification de l\'authentification';
    }
    notifyListeners();
  }

  // Hacher le mot de passe
  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Inscription
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      // Vérifier si l'email existe déjà
      String? existingUsers = await _storage.read(key: 'users');
      List<dynamic> users = existingUsers != null
          ? json.decode(existingUsers)
          : [];

      bool emailExists = users.any((user) => user['email'] == email.toLowerCase());
      if (emailExists) {
        _errorMessage = 'Cet email est déjà utilisé';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }

      // Créer le nouvel utilisateur
      final newUser = UserModel(
        id: const Uuid().v4(),
        fullName: fullName.trim(),
        email: email.toLowerCase().trim(),
        passwordHash: _hashPassword(password),
        createdAt: DateTime.now(),
      );

      // Ajouter l'utilisateur à la liste
      users.add(newUser.toJson());
      await _storage.write(key: 'users', value: json.encode(users));

      // Marquer que ce n'est plus la première fois
      await _storage.write(key: 'first_time', value: 'false');
      _isFirstTime = false;

      // Connecter l'utilisateur automatiquement
      _currentUser = newUser;
      await _storage.write(key: 'current_user', value: json.encode(newUser.toJson()));

      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de l\'inscription: ${e.toString()}';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  // Connexion
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      // Récupérer les utilisateurs
      String? existingUsers = await _storage.read(key: 'users');
      if (existingUsers == null) {
        _errorMessage = 'Aucun compte trouvé. Veuillez vous inscrire.';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }

      List<dynamic> users = json.decode(existingUsers);
      String passwordHash = _hashPassword(password);

      // Chercher l'utilisateur
      var userJson = users.firstWhere(
        (user) =>
            user['email'] == email.toLowerCase().trim() &&
            user['passwordHash'] == passwordHash,
        orElse: () => null,
      );

      if (userJson == null) {
        _errorMessage = 'Email ou mot de passe incorrect';
        _status = AuthStatus.error;
        notifyListeners();
        return false;
      }

      // Mettre à jour la dernière connexion
      UserModel user = UserModel.fromJson(userJson);
      user = user.copyWith(lastLoginAt: DateTime.now());

      // Sauvegarder l'utilisateur connecté
      _currentUser = user;
      await _storage.write(key: 'current_user', value: json.encode(user.toJson()));

      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de la connexion: ${e.toString()}';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  // Déconnexion
  Future<void> logout() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      await _storage.delete(key: 'current_user');
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
    } catch (e) {
      _errorMessage = 'Erreur lors de la déconnexion';
      _status = AuthStatus.error;
    }
    notifyListeners();
  }

  // Changer le mot de passe
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) return false;

    try {
      String currentHash = _hashPassword(currentPassword);
      if (currentHash != _currentUser!.passwordHash) {
        _errorMessage = 'Mot de passe actuel incorrect';
        notifyListeners();
        return false;
      }

      // Mettre à jour le mot de passe
      String? existingUsers = await _storage.read(key: 'users');
      if (existingUsers != null) {
        List<dynamic> users = json.decode(existingUsers);
        int userIndex = users.indexWhere((u) => u['id'] == _currentUser!.id);

        if (userIndex != -1) {
          users[userIndex]['passwordHash'] = _hashPassword(newPassword);
          await _storage.write(key: 'users', value: json.encode(users));

          _currentUser = _currentUser!.copyWith(
            passwordHash: _hashPassword(newPassword),
          );
          await _storage.write(
            key: 'current_user',
            value: json.encode(_currentUser!.toJson()),
          );
        }
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors du changement de mot de passe';
      notifyListeners();
      return false;
    }
  }

  // Modifier le profil (nom)
  Future<bool> updateProfile({required String fullName}) async {
    if (_currentUser == null) return false;
    try {
      String? existingUsers = await _storage.read(key: 'users');
      if (existingUsers != null) {
        List<dynamic> users = json.decode(existingUsers);
        int idx = users.indexWhere((u) => u['id'] == _currentUser!.id);
        if (idx != -1) {
          users[idx]['fullName'] = fullName.trim();
          await _storage.write(key: 'users', value: json.encode(users));
          _currentUser = _currentUser!.copyWith(fullName: fullName.trim());
          await _storage.write(
              key: 'current_user',
              value: json.encode(_currentUser!.toJson()));
          notifyListeners();
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Vérifier le mot de passe de l'utilisateur connecté
  bool verifyPassword(String password) {
    if (_currentUser == null) return false;
    return _hashPassword(password) == _currentUser!.passwordHash;
  }

  // Réinitialiser l'erreur
  void clearError() {
    _errorMessage = null;
    if (_status == AuthStatus.error) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }
}
