import 'package:hef_mobile/models/ingredient.dart';

/// Sends one request and returns the decoded JSON body (or null for empty
/// responses). Should throw when the request fails.
typedef IngredientTransport = Future<Object?> Function(
  String method,
  String path, {
  Object? body,
});

class IngredientApiException implements Exception {
  const IngredientApiException(this.message);

  final String message;

  @override
  String toString() => 'IngredientApiException: $message';
}

class IngredientApi {
  IngredientApi(this._send);

  /// Change this if your Django route is different.
  static const String basePath = '/api/v1/ingredients/';

  final IngredientTransport _send;

  String _detailPath(int id) => '$basePath$id/';

  Future<List<Ingredient>> list() async {
    final data = await _send('GET', basePath);
    final rawList = switch (data) {
      List<dynamic>() => data,
      // DRF pagination: {"count": .., "results": [..]}
      {'results': final List<dynamic> results} => results,
      _ => throw const IngredientApiException('Unexpected response format'),
    };
    return rawList
        .map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Ingredient> create(IngredientInput input) async {
    final data = await _send('POST', basePath, body: input.toJson());
    return _parseOne(data);
  }

  Future<Ingredient> update(int id, IngredientInput input) async {
    final data = await _send('PUT', _detailPath(id), body: input.toJson());
    return _parseOne(data);
  }

  Future<void> delete(int id) async {
    await _send('DELETE', _detailPath(id));
  }

  Ingredient _parseOne(Object? data) {
    if (data is Map<String, dynamic>) return Ingredient.fromJson(data);
    throw const IngredientApiException('Unexpected response format');
  }
}
