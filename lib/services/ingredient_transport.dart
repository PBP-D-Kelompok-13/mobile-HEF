import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/ingredient_api.dart';

/// Connects [IngredientApi] to [ApiClient].
///
/// [tokenProvider] returns the current auth token (read lazily, so it is
/// always up to date after login/logout). Throws a 401 [ApiException] when
/// there is no token.
IngredientTransport ingredientTransportFor(
  ApiClient client,
  String? Function() tokenProvider,
) {
  return (String method, String path, {Object? body}) {
    final token = tokenProvider();
    if (token == null || token.isEmpty) {
      throw const ApiException(401, 'Not signed in');
    }
    return client.ingredientRequest(method, path, token: token, body: body);
  };
}
