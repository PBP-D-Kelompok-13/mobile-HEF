import 'package:hef_mobile/models/product.dart';

typedef ProductTransport = Future<Object?> Function(
  String method,
  String path, {
  Map<String, String>? queryParameters,
  Object? body,
});

class ProductApiException implements Exception {
  const ProductApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BookmarkToggleResult {
  const BookmarkToggleResult({
    required this.saved,
    required this.message,
  });

  final bool saved;
  final String message;
}

class ProductApi {
  ProductApi(this._send);

  static const String basePath = '/api/v1/products/';

  final ProductTransport _send;

  String _detailPath(String barcode) => '$basePath${barcode.trim()}/';

  Future<ProductPage> list({
    String query = '',
    String category = 'all',
    String eco = '',
    String nutri = '',
    bool savedOnly = false,
    String sort = 'eco',
    int page = 1,
  }) async {
    final trimmedQuery = query.trim();
    final params = <String, String>{
      if (trimmedQuery.isNotEmpty) 'q': trimmedQuery,
      if (category.isNotEmpty && category != 'all') 'category': category,
      if (eco.isNotEmpty) 'eco': eco.toLowerCase(),
      if (nutri.isNotEmpty) 'nutri': nutri.toLowerCase(),
      if (savedOnly) 'saved': '1',
      if (sort.isNotEmpty) 'sort': sort,
      if (page > 1) 'page': page.toString(),
    };
    final data = await _send(
      'GET',
      basePath,
      queryParameters: params.isEmpty ? null : params,
    );
    return ProductPage.fromJson(data);
  }

  Future<Product> detail(String barcode) async {
    final data = await _send('GET', _detailPath(barcode));
    return _parseProduct(data);
  }

  Future<Product> lookupBarcode(String barcode) async {
    final code = barcode.trim();
    if (!isValidBarcode(code)) {
      throw const ProductApiException(
        'Please enter a valid barcode (8-14 digits).',
      );
    }
    final data = await _send('POST', '${basePath}lookup/$code/');
    return _parseProduct(data);
  }

  Future<BookmarkToggleResult> toggleBookmark(String barcode) async {
    final data = await _send(
      'POST',
      '${_detailPath(barcode)}bookmark/',
    );
    if (data is Map<String, dynamic>) {
      return BookmarkToggleResult(
        saved: (data['saved'] as bool?) ?? false,
        message: (data['message'] as String?) ?? '',
      );
    }
    throw const ProductApiException('Unexpected bookmark response format');
  }

  Future<Product> create(ProductInput input) async {
    final data = await _send('POST', basePath, body: input.toJson());
    return _parseProduct(data);
  }

  Future<Product> update(String barcode, ProductInput input) async {
    final data = await _send(
      'PATCH',
      _detailPath(barcode),
      body: input.toJson(includeBarcode: false),
    );
    return _parseProduct(data);
  }

  Future<void> delete(String barcode) async {
    await _send('DELETE', _detailPath(barcode));
  }

  Product _parseProduct(Object? data) {
    if (data is Map<String, dynamic>) return Product.fromJson(data);
    throw const ProductApiException('Unexpected product response format');
  }
}
