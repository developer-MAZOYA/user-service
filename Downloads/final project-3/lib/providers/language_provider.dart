import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  Locale _currentLocale = const Locale('en');
  bool _isLoading = false;
  
  Locale get currentLocale => _currentLocale;
  bool get isLoading => _isLoading;
  
  LanguageProvider() {
    _loadSavedLanguage();
  }
  
  Future<void> _loadSavedLanguage() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('language_code') ?? 'en';
      _currentLocale = Locale(languageCode);
    } catch (e) {
      debugPrint('Error loading language: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> changeLanguage(String languageCode) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      _currentLocale = Locale(languageCode);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language_code', languageCode);
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving language: $e');
      _isLoading = false;
      notifyListeners();
    }
  }
  
  String getCurrentLanguage() {
    return _currentLocale.languageCode;
  }
}