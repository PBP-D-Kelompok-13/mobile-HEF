import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _RecordedCall {
  const _RecordedCall(this.method, this.path, this.queryParameters, this.body);

  final String method;
  final String path;
  final Map<String, String>? queryParameters;
  final Object? body;
}

void main() {
  group('ProductApi', () {
    late List<_RecordedCall> calls;
    Object? nextResponse;

    ProductApi makeApi() {
      calls = [];
      return ProductApi((method, path, {queryParameters, body}) async {
        calls.add(_RecordedCall(method, path, queryParameters, body));
        return nextResponse;
      });
    }

    test('list passes search, filters, sort, and page parameters', () async {
      final api = makeApi();
      nextResponse = {
        'count': 1,
        'next': null,
        'results': [
          {'barcode': '3017620422003', 'name': 'Oat Milk', 'eco_grade': 'a'},
        ],
      };

      final page = await api.list(
        query: 'oat',
        category: 'Beverages',
        eco: 'a',
        nutri: 'b',
        savedOnly: true,
        sort: 'name',
        page: 2,
      );

      expect(page.count, 1);
      expect(page.results.single.name, 'Oat Milk');
      expect(calls.single.method, 'GET');
      expect(calls.single.path, '/api/v1/products/');
      expect(calls.single.queryParameters, {
        'q': 'oat',
        'category': 'Beverages',
        'eco': 'a',
        'nutri': 'b',
        'saved': '1',
        'sort': 'name',
        'page': '2',
      });
    });

    test('detail fetches single product by barcode', () async {
      final api = makeApi();
      nextResponse = {
        'barcode': '3017620422003',
        'name': 'Nutella',
        'eco_grade': 'd',
      };

      final product = await api.detail('3017620422003');
      expect(product.barcode, '3017620422003');
      expect(calls.single.method, 'GET');
      expect(calls.single.path, '/api/v1/products/3017620422003/');
    });

    test(
      'lookupBarcode rejects invalid barcode before calling network',
      () async {
        final api = makeApi();
        await expectLater(
          () => api.lookupBarcode('12ab'),
          throwsA(isA<ProductApiException>()),
        );
        expect(calls, isEmpty);
      },
    );

    test(
      'lookupBarcode posts to lookup endpoint and returns product',
      () async {
        final api = makeApi();
        nextResponse = {
          'barcode': '3017620422003',
          'name': 'Imported Oat Milk',
        };

        final product = await api.lookupBarcode(' 3017620422003 ');
        expect(product.name, 'Imported Oat Milk');
        expect(calls.single.method, 'POST');
        expect(calls.single.path, '/api/v1/products/lookup/3017620422003/');
      },
    );

    test('toggleBookmark posts and returns saved state and message', () async {
      final api = makeApi();
      nextResponse = {'saved': true, 'message': 'Saved Oat Milk.'};

      final result = await api.toggleBookmark('3017620422003');
      expect(result.saved, isTrue);
      expect(result.message, 'Saved Oat Milk.');
      expect(calls.single.method, 'POST');
      expect(calls.single.path, '/api/v1/products/3017620422003/bookmark/');
    });

    test(
      'create, update, and delete use expected methods and payloads',
      () async {
        final api = makeApi();
        const input = ProductInput(
          barcode: '2000000099999',
          name: 'Home Granola',
          category: 'Breakfast',
        );
        nextResponse = {'barcode': '2000000099999', 'name': 'Home Granola'};

        final created = await api.create(input);
        expect(created.name, 'Home Granola');
        expect(calls.last.method, 'POST');
        expect(calls.last.path, '/api/v1/products/');
        expect(
          (calls.last.body as Map<String, dynamic>)['barcode'],
          '2000000099999',
        );

        final updated = await api.update('2000000099999', input);
        expect(updated.barcode, '2000000099999');
        expect(calls.last.method, 'PATCH');
        expect(calls.last.path, '/api/v1/products/2000000099999/');
        expect(
          (calls.last.body as Map<String, dynamic>).containsKey('barcode'),
          isFalse,
        );

        nextResponse = null;
        await api.delete('2000000099999');
        expect(calls.last.method, 'DELETE');
        expect(calls.last.path, '/api/v1/products/2000000099999/');
      },
    );
  });

  group('ApiClient.productRequest', () {
    test('omits Authorization header for guest requests and sends it when logged in', () async {
      final headersSeen = <Map<String, String>>[];
      final mockClient = MockClient((request) async {
        headersSeen.add(Map<String, String>.from(request.headers));
        return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
      });
      final client = ApiClient(
        client: mockClient,
        baseUrl: 'http://test.local',
      );

      await client.productRequest('GET', '/api/v1/products/');
      expect(headersSeen.last.containsKey('Authorization'), isFalse);

      await client.productRequest(
        'GET',
        '/api/v1/products/',
        token: 'secret-token',
        queryParameters: {'q': 'oat'},
      );
      expect(headersSeen.last['Authorization'], 'Token secret-token');
    });
  });
}
