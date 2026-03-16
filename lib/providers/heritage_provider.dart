// GuardID — Provider Héritage Digital
// Auteur : KEITA Abdou Karim

import 'package:flutter/foundation.dart';
import '../models/heritage_model.dart';
import '../services/heritage_service.dart';

class HeritageProvider extends ChangeNotifier {
  final HeritageService _service = HeritageService();

  HeritageConfig? _config;
  bool _isLoaded = false;
  int _daysSinceActivity = 0;

  HeritageConfig? get config => _config;
  bool get isLoaded => _isLoaded;
  bool get isEnabled => _config?.isEnabled ?? false;
  int get daysSinceActivity => _daysSinceActivity;

  Future<void> loadConfig() async {
    _config = await _service.loadConfig();
    _daysSinceActivity = await _service.daysSinceLastActivity();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> saveConfig(HeritageConfig config) async {
    await _service.saveConfig(config);
    _config = config;
    notifyListeners();
  }

  Future<void> updateLastActivity() async {
    await _service.updateLastActivity();
    _daysSinceActivity = 0;
  }

  Future<bool> checkInactivity() async =>
      _service.isInactivityThresholdReached();

  HeritageService get service => _service;
}
