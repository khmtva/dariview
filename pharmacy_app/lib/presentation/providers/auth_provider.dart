import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../core/services/network_service.dart';
import '../../core/constants/app_constants.dart';

enum UserRole { user, admin }

class UserModel {
  final String id;
  final String email;
  final String username;
  final String? fullName;
  final UserRole role;
  final bool isActive;

  UserModel({
    required this.id,
    required this.email,
    required this.username,
    this.fullName,
    required this.role,
    required this.isActive,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      username: json['username'] as String,
      fullName: json['full_name'] as String?,
      role: json['role'] == 'admin' ? UserRole.admin : UserRole.user,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  bool get isAdmin => role == UserRole.admin;
}

class AuthProvider extends ChangeNotifier {
  final NetworkService _networkService = NetworkService();
  final SharedPreferences _prefs;

  UserModel? _currentUser;
  String? _token;
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._prefs) {
    _loadAuthData();
  }

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null && _token != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  Future<void> _loadAuthData() async {
    final token = _prefs.getString('auth_token');
    final userJson = _prefs.getString('user_data');

    if (token != null && userJson != null) {
      try {
        _token = token;
        _currentUser = UserModel.fromJson(json.decode(userJson));
        // Устанавливаем токен в NetworkService
        _networkService.setAuthToken(_token);
        notifyListeners();
      } catch (e) {
        await _clearAuthData();
      }
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/auth/login-json';
      final response = await _networkService.post(
        endpoint,
        body: {
          'email': email,
          'password': password,
        },
      );

      _token = response['access_token'] as String;

      // Получаем информацию о пользователе
      final userResponse = await _networkService.get(
        '${AppConstants.apiVersion}/auth/me',
        headers: {'Authorization': 'Bearer $_token'},
      );

      _currentUser = UserModel.fromJson(userResponse);

      // Сохраняем данные
      await _prefs.setString('auth_token', _token!);
      await _prefs.setString('user_data', json.encode(userResponse));

      // Устанавливаем токен в NetworkService
      _networkService.setAuthToken(_token);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Ошибка входа: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String username,
    required String password,
    String? fullName,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/auth/register';
      final response = await _networkService.post(
        endpoint,
        body: {
          'email': email,
          'username': username,
          'password': password,
          if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
        },
      );

      // После регистрации автоматически входим
      return await login(email, password);
    } catch (e) {
      _error = 'Ошибка регистрации: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _clearAuthData();
    _currentUser = null;
    _token = null;
    _networkService.setAuthToken(null);
    notifyListeners();
  }

  Future<void> _clearAuthData() async {
    await _prefs.remove('auth_token');
    await _prefs.remove('user_data');
  }

  Map<String, String>? getAuthHeaders() {
    if (_token == null) return null;
    return {'Authorization': 'Bearer $_token'};
  }
}

