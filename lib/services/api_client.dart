import 'dart:convert';

import 'package:hef_mobile/config.dart';
import 'package:hef_mobile/models/user.dart';
import 'package:http/http.dart' as http;


/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
    ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
      : _client = client ?? http.Client();

    final http.Client _client;
    final String baseUrl;

    Uri _uri(String path) => Uri.parse('$baseUrl$path');

    Future<String> obtainToken(String username, String password) async {
      final response = await _client.post(
        _uri('/api/v1/auth/token/'),
        headers: const {
          'Content-Type' : 'application/json',
          'Accept' : 'application/json',
        },
        body: jsonEncode({
          'username' : username,
          'password' : password,
        })
      );

      _ensureSuccess(response);

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      return decoded['token'] as String;
    }

    Future<void> logout({required String token}) async {
      final response = await _client.post(
        _uri('/api/v1/auth/logout/'),
        headers: {
          'Authorization' : 'Token $token',
          'Accept': 'application/json',
        },
      );

      _ensureSuccess(response);
    }

    Future<User> getUserProfile({required String token}) async {
      final response = await _client.get(
        _uri('/api/v1/user/'),
        headers: {
          'Authorization' : 'Token $token',
          'Accept' : 'application/json',
        }
      );

      _ensureSuccess(response);

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      return User.fromJson(decoded);
    }

    void _ensureSuccess(http.Response response) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }
      throw ApiException(response.statusCode, response.body);
  }
}