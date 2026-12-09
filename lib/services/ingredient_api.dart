import 'package:hef_mobile/models/ingredient.dart';

/// Sends one JSON request and returns the decoded JSON body (or null for
/// empty responses). Should throw when the request fails.
typedef IngredientTransport = Future<Object?> Function(
  String method,
  String path, {
  Object? body,
});

/// Sends a multipart request with the ingredient fields plus one image.
typedef IngredientUploadTransport = Future<Object?> Function(
  String method,
  String path, {
  required Map<String, String> fields,
  required IngredientPhoto photo,
});

class IngredientApiException implements Exception {
  const IngredientApiException(this.message);

  final String message;

  @override
  String toString() => 'IngredientApiException: $message';
}

class IngredientApi {
  IngredientApi(this._send, {this._upload});

  /// Change this if your Django route is different.
  static const String basePath = '/api/v1/ingredients/';

  final IngredientTransport _send;
  final IngredientUploadTransport? _upload;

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

  Future<Ingredient> create(IngredientInput input) =>
      _save('POST', basePath, input);

  Future<Ingredient> update(int id, IngredientInput input) =>
      _save('PUT', _detailPath(id), input);

  Future<void> delete(int id) async {
    await _send('DELETE', _detailPath(id));
  }

  /// JSON when there is no new photo, multipart when there is one.
  Future<Ingredient> _save(
    String method,
    String path,
    IngredientInput input,
  ) async {
    final photo = input.photo;
    final Object? data;
    if (photo == null) {
      data = await _send(method, path, body: input.toJson());
    } else {
      final upload = _upload;
      if (upload == null) {
        throw const IngredientApiException('Photo upload is not configured');
      }
      data = await upload(method, path, fields: input.toFields(), photo: photo);
    }
    return _parseOne(data);
  }

  Ingredient _parseOne(Object? data) {
    if (data is Map<String, dynamic>) return Ingredient.fromJson(data);
    throw const IngredientApiException('Unexpected response format');
  }
}
