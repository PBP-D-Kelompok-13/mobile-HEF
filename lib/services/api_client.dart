import 'dart:convert';
import 'dart:typed_data';

import 'package:hef_mobile/config.dart';
import 'package:hef_mobile/models/compare_product.dart';
import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/models/user.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  String get userMessage {
    if (statusCode == 401) return 'Your username or password is incorrect.';
    if (statusCode == 403) return 'You do not have permission to do that.';
    if (statusCode == 404) return 'The requested account could not be found.';
    if (statusCode == 429) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (statusCode >= 500) {
      return 'Something went wrong on our server. Please try again later.';
    }

    try {
      final decoded = jsonDecode(message);
      final details = _formatDetails(decoded);
      if (details.isNotEmpty) return details;
    } catch (_) {
      // Non-JSON responses use the status-based message below.
    }

    if (statusCode == 400 || statusCode == 422) {
      return 'Please check the information you entered and try again.';
    }
    if (statusCode == 409) return 'That information is already in use.';
    return 'The request could not be completed. Please try again.';
  }

  String _formatDetails(dynamic value) {
    if (value is String) return _cleanDetail(value);
    if (value is List) {
      return value
          .map(_formatDetails)
          .where((detail) => detail.isNotEmpty)
          .join('\n');
    }
    if (value is Map) {
      final details = <String>[];
      for (final entry in value.entries) {
        final detail = _formatDetails(entry.value);
        if (detail.isEmpty) continue;

        final key = entry.key.toString();
        if (key == 'detail' ||
            key == 'message' ||
            key == 'error' ||
            key == 'non_field_errors') {
          details.add(detail);
        } else {
          details.add('${_fieldLabel(key)}: $detail');
        }
      }
      return details.join('\n');
    }
    return '';
  }

  String _cleanDetail(String detail) {
    final cleaned = detail.trim();
    if (cleaned.isEmpty ||
        cleaned.startsWith('<') ||
        cleaned.contains('{') ||
        cleaned.contains('}')) {
      return '';
    }
    if (cleaned.toLowerCase().contains(
      'unable to log in with provided credentials',
    )) {
      return 'Username or password is incorrect.';
    }
    if (cleaned.toLowerCase().contains(
      'authentication credentials were not provided',
    )) {
      return 'Please sign in to continue.';
    }
    return cleaned;
  }

  String _fieldLabel(String field) {
    switch (field) {
      case 'username':
        return 'Username';
      case 'email':
        return 'Email';
      case 'date_of_birth':
        return 'Date of birth';
      case 'password':
        return 'Password';
      case 'password2':
        return 'Confirm password';
      case 'old_password':
        return 'Current password';
      case 'new_password':
        return 'New password';
      case 'new_password2':
        return 'Confirm new password';
      default:
        return field
            .replaceAll('_', ' ')
            .split(' ')
            .map(
              (part) => part.isEmpty
                  ? part
                  : '${part[0].toUpperCase()}${part.substring(1)}',
            )
            .join(' ');
    }
  }

  @override
  String toString() => userMessage;
}

class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<CompareProduct>> searchCompareProducts(String query) async {
    final uri = _uri('/api/products/').replace(
      queryParameters: {
        'sort': 'name',
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return _fetchComparisonProducts(uri);
  }

  Future<List<CompareProduct>> compareProducts(List<String> barcodes) {
    final uri = _uri('/api/v1/comparisons/')
        .replace(queryParameters: {'barcode': barcodes});
    return _fetchComparisonProducts(uri);
  }

  Future<List<CompareProduct>> _fetchComparisonProducts(Uri uri) async {
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response);
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (data['results'] as List)
        .map((item) => CompareProduct.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<User> registerUser({
    required String username,
    required String email,
    required String dateOfBirth,
    required String password,
    required String password2,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/auth/register/'),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'email': email,
        'date_of_birth': dateOfBirth,
        'password': password,
        'password2': password2,
      }),
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return User.fromJson(decoded);
  }

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    return decoded['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
    );

    _ensureSuccess(response);
  }

  Future<void> deleteAccount({required String token}) async {
    final response = await _client.delete(
      _uri('/api/v1/user/'),
      headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
    );

    _ensureSuccess(response);
  }

  Future<void> deactivateAccount({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/user/deactivate/'),
      headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
    );

    _ensureSuccess(response);
  }

  Future<void> reactivateAccount({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/auth/reactivate/'),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'email': email, 'password': password}),
    );

    _ensureSuccess(response);
  }

  Future<User> getUserProfile({required String token}) async {
    final response = await _client.get(
      _uri('/api/v1/user/'),
      headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    return User.fromJson(decoded);
  }

  Future<User> updateUserProfile({
    required String token,
    required String username,
    required String email,
    required String dateOfBirth,
  }) async {
    final response = await _client.patch(
      _uri('/api/v1/user/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'email': email,
        'date_of_birth': dateOfBirth,
      }),
    );

    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return User.fromJson(decoded);
  }

  Future<void> changePassword({
    required String token,
    required String oldPassword,
    required String newPassword,
    required String newPassword2,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/user/password/'),
      headers: {
        'Authorization': 'Token $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password2': newPassword2,
      }),
    );

    _ensureSuccess(response);
  }

  Future<RecipeSearchResult> discoverRecipes({
    required String token,
    String query = '',
    String? diet,
    int? maxReadyTime,
    String sort = 'popularity',
    int offset = 0,
  }) async {
    final url = _uri('/api/v1/recipes/discover/').replace(
      queryParameters: {
        if (query.isNotEmpty) 'query': query,
        'diet': ?diet,
        if (maxReadyTime != null) 'max_ready_time': maxReadyTime.toString(),
        'sort': sort,
        if (offset > 0) 'offset': offset.toString(),
      },
    );
    final json = await _recipeRequest('GET', url, token);
    return RecipeSearchResult.fromJson(json);
  }

  Future<SavedRecipeResults> listSavedRecipes({
    required String token,
    SavedRecipeSource? source,
    String query = '',
    String sort = 'newest',
    int offset = 0,
    int limit = 3,
  }) async {
    final url = _uri('/api/v1/recipes/').replace(
      queryParameters: {
        'source': ?source?.name,
        'sort': sort,
        'limit': limit.toString(),
        if (query.isNotEmpty) 'query': query,
        if (offset != 0) 'offset': offset.toString(),
      },
    );
    final json = await _recipeRequest('GET', url, token);
    return SavedRecipeResults.fromJson(json);
  }

  Future<List<String>> suggestRecipeIngredients({
    required String token,
    required String query,
  }) async {
    final term = String.fromCharCodes(query.trim().runes.take(80));
    if (term.runes.length < 2) return const [];
    final url = _uri('/api/v1/recipes/ingredient-suggestions/')
        .replace(queryParameters: {'query': term});
    final json = await _recipeRequest('GET', url, token);
    return [
      for (final item in json['results'] as List<dynamic>)
        if (item case {'name': final String name}) name,
    ];
  }

  Future<RecipeResult<SavedRecipeSummary>> saveAuthoredRecipe({
    required String token,
    required RecipeAuthorInput input,
    required bool analyze,
    int? id,
    RecipePhotoUpload? photo,
    bool removePhoto = false,
  }) async {
    final method = id == null ? 'POST' : 'PATCH';
    final url = _uri(id == null ? '/api/v1/recipes/' : '/api/v1/recipes/$id/');
    final body = input.toJson(analyze: analyze);
    if (removePhoto) body['remove_photo'] = true;
    final Map<String, dynamic> json;
    if (photo == null) {
      json = await _recipeRequest(method, url, token, body: body);
    } else {
      final request = http.MultipartRequest(method, url);
      request.fields.addAll({
        for (final entry in body.entries)
          entry.key: entry.value is List
              ? jsonEncode(entry.value)
              : entry.value.toString(),
      });
      request.files.add(
        http.MultipartFile.fromBytes(
          'photo',
          photo.bytes,
          filename: photo.fileName,
          contentType: MediaType('image', photo.subtype),
        ),
      );
      json = _recipeJson(
        await _sendRecipeRequest(
          request,
          token,
          timeout: const Duration(seconds: 45),
        ),
      );
    }
    return RecipeResult.fromJson(json, SavedRecipeSummary.fromJson(json));
  }

  Future<Uint8List> getSavedRecipePhoto({
    required String token,
    required int id,
  }) async {
    final response = await _sendRecipeRequest(
      http.Request('GET', _uri('/api/v1/recipes/$id/photo/')),
      token,
    );
    return response.bodyBytes;
  }

  Future<RecipeResult<SavedRecipeSummary>> getSavedRecipe({
    required String token,
    required int id,
  }) async {
    final json = await _recipeRequest(
      'GET',
      _uri('/api/v1/recipes/$id/'),
      token,
    );
    return RecipeResult.fromJson(json, SavedRecipeSummary.fromJson(json));
  }

  Future<RecipeResult<DiscoveredRecipe>> getSpoonacularRecipe({
    required String token,
    required int spoonacularId,
  }) async {
    final json = await _recipeRequest(
      'GET',
      _uri('/api/v1/recipes/spoonacular/$spoonacularId/'),
      token,
    );
    return RecipeResult.fromJson(json, DiscoveredRecipe.fromJson(json));
  }

  Future<int> saveSpoonacularRecipe({
    required String token,
    required int spoonacularId,
  }) async {
    final json = await _recipeRequest(
      'POST',
      _uri('/api/v1/recipes/spoonacular/$spoonacularId/save/'),
      token,
    );
    return json['id'] as int;
  }

  Future<void> removeRecipeBookmark({
    required String token,
    required int savedId,
  }) => deleteSavedRecipe(token: token, id: savedId);

  Future<Object?> ingredientRequest(
    String method,
    String path, {
    required String token,
    Object? body,
  }) async {
    final request = http.Request(method, _uri(path));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await _sendRecipeRequest(request, token);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Multipart request with one image (used by the ingredient inventory).
  Future<Object?> ingredientUpload(
    String method,
    String path, {
    required String token,
    required Map<String, String> fields,
    required String fileName,
    required Uint8List bytes,
    required String subtype,
  }) async {
    final request = http.MultipartRequest(method, _uri(path));
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: fileName,
        contentType: MediaType('image', subtype),
      ),
    );
    final response = await _sendRecipeRequest(
      request,
      token,
      timeout: const Duration(seconds: 45),
    );
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<Object?> productRequest(
    String method,
    String path, {
    String? token,
    Map<String, String>? queryParameters,
    Object? body,
  }) async {
    final base = _uri(path);
    final url = queryParameters == null || queryParameters.isEmpty
        ? base
        : base.replace(queryParameters: queryParameters);
    final request = http.Request(method, url);
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Token $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 20));
    _ensureSuccess(response);
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<void> deleteSavedRecipe({
    required String token,
    required int id,
  }) async {
    await _recipeRequest('DELETE', _uri('/api/v1/recipes/$id/'), token);
  }

  Future<Map<String, dynamic>> _recipeRequest(
    String method,
    Uri url,
    String token, {
    Map<String, Object>? body,
  }) async {
    final request = http.Request(method, url);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return _recipeJson(await _sendRecipeRequest(request, token));
  }

  Future<http.Response> _sendRecipeRequest(
    http.BaseRequest request,
    String token, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    request.headers.addAll({
      'Authorization': 'Token $token',
      'Accept': 'application/json',
    });
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout);
    _ensureSuccess(response);
    return response;
  }

  Map<String, dynamic> _recipeJson(http.Response response) {
    if (response.statusCode == 204) return const {};
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
