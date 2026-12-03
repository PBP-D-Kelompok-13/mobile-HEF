import 'package:flutter/foundation.dart';
import 'package:hef_mobile/services/api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken}) : _token = initialToken;

  final ApiClient _apiClient;
  String? _token;

  // Getters for the token and isLoggedIn boolean
  String? get token => _token;
  bool get isLoggedIn => _token != null;

  void clearSession() {
    if (_token == null) return;
    _token = null;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    _token = await _apiClient.obtainToken(username, password);
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;

    try {
      await _apiClient.logout(token: current);
    } finally {
      clearSession();
    }
  }
}
