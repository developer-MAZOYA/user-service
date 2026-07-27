import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ProgressProvider extends ChangeNotifier {
  Map<String, dynamic> _progress = {};
  bool _isLoading = false;
  
  Map<String, dynamic> get progress => _progress;
  bool get isLoading => _isLoading;
  
  ProgressProvider() {
    _loadProgress();
  }
  
  Future<void> _loadProgress() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final progressString = prefs.getString('user_progress');
      
      if (progressString != null) {
        _progress = Map<String, dynamic>.from(json.decode(progressString));
      } else {
        _initializeProgress();
      }
    } catch (e) {
      debugPrint('Error loading progress: $e');
      _initializeProgress();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void _initializeProgress() {
    _progress = {
      'hardware': {
        'input_devices': {'completed': false, 'score': 0, 'quiz_attempted': false},
        'output_devices': {'completed': false, 'score': 0, 'quiz_attempted': false},
        'storage_devices': {'completed': false, 'score': 0, 'quiz_attempted': false},
        'internal_components': {'completed': false, 'score': 0, 'quiz_attempted': false},
      },
      'operating_system': {
        'completed': false,
        'score': 0,
        'quiz_attempted': false,
      },
      'total_score': 0,
      'modules_completed_count': 0,
    };
    _saveProgress();
  }
  
  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_progress', json.encode(_progress));
    } catch (e) {
      debugPrint('Error saving progress: $e');
    }
  }
  
  Future<void> markQuizCompleted(String module, String topic, int score) async {
    if (module == 'hardware') {
      final currentScore = _progress['hardware'][topic]['score'] as int;
      if (score > currentScore) {
        _progress['hardware'][topic]['score'] = score;
      }
      _progress['hardware'][topic]['completed'] = true;
      _progress['hardware'][topic]['quiz_attempted'] = true;
    } else if (module == 'operating_system') {
      final currentScore = _progress['operating_system']['score'] as int;
      if (score > currentScore) {
        _progress['operating_system']['score'] = score;
      }
      _progress['operating_system']['completed'] = true;
      _progress['operating_system']['quiz_attempted'] = true;
    }
    
    _updateTotalScore();
    _updateModulesCompleted();
    await _saveProgress();
    notifyListeners();
  }
  
  void _updateTotalScore() {
    int total = 0;
    final hardware = _progress['hardware'];
    for (var topic in hardware.keys) {
      total += hardware[topic]['score'] as int;
    }
    total += _progress['operating_system']['score'] as int;
    _progress['total_score'] = total;
  }
  
  void _updateModulesCompleted() {
    int count = 0;
    final hardware = _progress['hardware'];
    for (var topic in hardware.keys) {
      if (hardware[topic]['completed'] == true) {
        count++;
      }
    }
    if (_progress['operating_system']['completed'] == true) {
      count++;
    }
    _progress['modules_completed_count'] = count;
  }
  
  Map<String, dynamic> getHardwareProgress() {
    return Map<String, dynamic>.from(_progress['hardware']);
  }
  
  Map<String, dynamic> getOSProgress() {
    return Map<String, dynamic>.from(_progress['operating_system']);
  }
  
  bool isModuleCompleted(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['completed'] as bool;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['completed'] as bool;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  int getModuleScore(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['score'] as int;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['score'] as int;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }
  
  bool hasAttemptedQuiz(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['quiz_attempted'] as bool;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['quiz_attempted'] as bool;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  // UNLOCK ALL: every hardware topic is always accessible, regardless of
  // whether earlier topics have been completed.
  bool isHardwareModuleUnlocked(String topic) {
    return true;
  }
  
  // UNLOCK ALL: Operating Systems is always accessible, regardless of
  // hardware completion status.
  bool isOSUnlocked() {
    return true;
  }
  
  Future<void> resetAllProgress() async {
    _initializeProgress();
    await _saveProgress();
    notifyListeners();
  }
}