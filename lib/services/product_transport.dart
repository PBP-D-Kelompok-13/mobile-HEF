import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/product_api.dart';

ProductTransport productTransportFor(
  ApiClient apiClient,
  String? Function() getToken,
) {
  return (method, path, {queryParameters, body}) {
    return apiClient.productRequest(
      method,
      path,
      token: getToken(),
      queryParameters: queryParameters,
      body: body,
    );
  };
}
