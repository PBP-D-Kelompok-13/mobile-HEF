import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/pages/product_discover_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('tapping Discover in Home bottom nav opens ProductDiscoverPage', (
    tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.url.path == '/api/v1/products/') {
        return http.Response(
          jsonEncode({
            'count': 1,
            'results': [
              {'barcode': '3017620422003', 'name': 'Oat Milk Organic'},
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final apiClient = ApiClient(
      client: mockClient,
      baseUrl: 'http://test.local',
    );
    await tester.pumpWidget(HefMobileApp(apiClient: apiClient));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDiscoverPage), findsOneWidget);
    expect(find.text('Oat Milk Organic'), findsOneWidget);
  });

  testWidgets(
    'tapping Scan Barcode tool card on Home opens ProductDiscoverPage',
    (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'count': 0, 'results': []}), 200);
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://test.local',
      );
      await tester.pumpWidget(HefMobileApp(apiClient: apiClient));
      await tester.pumpAndSettle();

      final scanCard = find.text('Scan Your Product’s Barcode');
      await tester.ensureVisible(scanCard);
      await tester.tap(scanCard);
      await tester.pumpAndSettle();

      expect(find.byType(ProductDiscoverPage), findsOneWidget);
    },
  );
}
