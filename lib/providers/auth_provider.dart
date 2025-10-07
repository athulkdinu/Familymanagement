import 'package:flutter/foundation.dart';
import '../models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  bool _isAuthenticated = false;
  static const String _passwordKey = 'admin_password';
  static const String _usernameKey = 'admin_username';

  // Emergency/Default credentials (unchangeable)
  static const String _emergencyUsername = 'admin';
  static const String _emergencyPassword = 'aacakd12345';

  // User-changeable credentials
  String _currentPassword = '123456789'; // Default password
  String _currentUsername = 'admin'; // Default username

  bool get isAuthenticated => _isAuthenticated;
  User? get currentUser => _currentUser;
  String get currentUsername => _currentUsername;
  String get emergencyUsername => _emergencyUsername;

  AuthProvider() {
    _loadCredentials();
  }

  Future<void> _loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    _currentPassword = prefs.getString(_passwordKey) ?? '123456789';
    _currentUsername = prefs.getString(_usernameKey) ?? 'admin';
  }

  Future<bool> login(String username, String password) async {
    // Check emergency credentials first (always available)
    if (username == _emergencyUsername && password == _emergencyPassword) {
      _currentUser = User(username: username, password: password);
      _isAuthenticated = true;
      notifyListeners();
      return true;
    }

    // Check user-changeable credentials
    if (username == _currentUsername && password == _currentPassword) {
      _currentUser = User(username: username, password: password);
      _isAuthenticated = true;
      notifyListeners();
      return true;
    }

    return false;
  }

  Future<bool> changePassword(
      String currentPassword, String newPassword) async {
    // Allow both current custom password and emergency password for resetting
    if (currentPassword != _currentPassword &&
        currentPassword != _emergencyPassword) {
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_passwordKey, newPassword);
      _currentPassword = newPassword;

      // Update current user's password if logged in
      if (_currentUser != null) {
        _currentUser =
            User(username: _currentUser!.username, password: newPassword);
      }

      notifyListeners();
      return true;
    } catch (e) {
      if (kDebugMode) developer.log('Error changing password: $e', name: 'AuthProvider');
      return false;
    }
  }

  Future<bool> changeUsername(String newUsername) async {
    if (newUsername.trim().isEmpty) {
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_usernameKey, newUsername.trim());
      _currentUsername = newUsername.trim();

      // Update current user's username if logged in
      if (_currentUser != null) {
        _currentUser = User(
            username: newUsername.trim(), password: _currentUser!.password);
      }

      notifyListeners();
      return true;
    } catch (e) {
      if (kDebugMode) developer.log('Error changing username: $e', name: 'AuthProvider');
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
