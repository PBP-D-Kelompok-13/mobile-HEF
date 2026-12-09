import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/ingredient_api.dart';

String _requireToken(String? Function() tokenProvider) {
  final token = tokenProvider();
  if (token == null || token.isEmpty) {
    throw const ApiException(401, 'Not signed in');
  }
  return token;
}

/// Connects [IngredientApi] to [ApiClient] for JSON requests.
///
/// [tokenProvider] returns the current auth token (read lazily, so it is
/// always up to date after login/logout). Throws a 401 [ApiException] when
/// there is no token.
IngredientTransport ingredientTransportFor(
  ApiClient client,
  String? Function() tokenProvider,
) {
  return (String method, String path, {Object? body}) {
    final token = _requireToken(tokenProvider);
    return client.ingredientRequest(method, path, token: token, body: body);
  };
}

/// Same, for multipart requests that carry a photo.
IngredientUploadTransport ingredientUploadTransportFor(
  ApiClient client,
  String? Function() tokenProvider,
) {
  return (
    String method,
    String path, {
    required Map<String, String> fields,
    required IngredientPhoto photo,
  }) {
    final token = _requireToken(tokenProvider);
    return client.ingredientUpload(
      method,
      path,
      token: token,
      fields: fields,
      fileName: photo.fileName,
      bytes: photo.bytes,
      subtype: photo.subtype,
    );
  };
}
