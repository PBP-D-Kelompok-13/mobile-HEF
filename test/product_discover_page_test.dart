import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/pages/product_discover_page.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:provider/provider.dart';

class _FakeAuthState extends AuthState {
  _FakeAuthState({String? token}) : _fakeToken = token, super(ApiClient());

  final String? _fakeToken;

  @override
  String? get token => _fakeToken;

  @override
  bool get isLoggedIn => _fakeToken != null && _fakeToken.isNotEmpty;
}

class _RecordedRequest {
  const _RecordedRequest(this.method, this.path, this.queryParameters);

  final String method;
  final String path;
  final Map<String, String>? queryParameters;
}

void main() {
  Widget buildApp({
    required ProductApi api,
    AuthState? authState,
    Future<String?> Function(BuildContext)? onScanBarcode,
    Map<String, WidgetBuilder>? routes,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthState>.value(
          value: authState ?? _FakeAuthState(),
        ),
        Provider<ProductApi>.value(value: api),
      ],
      child: MaterialApp(
        home: ProductDiscoverPage(onScanBarcode: onScanBarcode),
        routes: routes ??
            {
              AppRoutes.productDetail: (context) {
                final product =
                    ModalRoute.of(context)?.settings.arguments as Product?;
                return Scaffold(
                  body: Text('Detail: ${product?.name ?? ''}'),
                );
              },
              AppRoutes.productForm: (_) =>
                  const Scaffold(body: Text('Product Form')),
            },
      ),
    );
  }

  testWidgets('lists products from API and displays attribution', (
    tester,
  ) async {
    final api = ProductApi((method, path, {queryParameters, body}) async {
      return {
        'count': 2,
        'next': null,
        'results': [
          {
            'barcode': '3017620422003',
            'name': 'Oat Milk',
            'brand': 'GreenFields',
            'category': 'Beverages',
            'eco_grade': 'a',
            'nutri_grade': 'b',
          },
          {
            'barcode': '4000000000001',
            'name': 'Crunchy Bar',
            'brand': 'EcoSnack',
            'category': 'Snacks',
            'eco_grade': 'b',
            'nutri_grade': 'c',
          },
        ],
      };
    });

    await tester.pumpWidget(buildApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('Oat Milk'), findsOneWidget);
    expect(find.text('Crunchy Bar'), findsOneWidget);
    expect(find.textContaining('Open Food Facts'), findsOneWidget);
  });

  testWidgets('applies category filter and load more pagination', (
    tester,
  ) async {
    final requests = <_RecordedRequest>[];
    final api = ProductApi((method, path, {queryParameters, body}) async {
      requests.add(_RecordedRequest(method, path, queryParameters));
      final page = int.tryParse(queryParameters?['page'] ?? '1') ?? 1;
      if (page == 2) {
        return {
          'count': 2,
          'next': null,
          'results': [
            {'barcode': '2000000000002', 'name': 'Second Page Drink'},
          ],
        };
      }
      return {
        'count': 2,
        'next': 'http://test/api/v1/products/?page=2',
        'results': [
          {
            'barcode': '2000000000001',
            'name': 'First Page Drink',
            'category': 'Beverages',
          },
        ],
      };
    });

    await tester.pumpWidget(buildApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Beverages'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters?['category'], 'Beverages');

    await tester.tap(find.byKey(const Key('discover_load_more')));
    await tester.pumpAndSettle();

    expect(requests.last.queryParameters?['page'], '2');
    expect(find.text('First Page Drink'), findsOneWidget);
    expect(find.text('Second Page Drink'), findsOneWidget);
  });

  testWidgets('guest bookmark shows login prompt without calling API', (
    tester,
  ) async {
    final requests = <_RecordedRequest>[];
    final api = ProductApi((method, path, {queryParameters, body}) async {
      requests.add(_RecordedRequest(method, path, queryParameters));
      return {
        'count': 1,
        'results': [
          {'barcode': '3017620422003', 'name': 'Oat Milk', 'is_saved': false},
        ],
      };
    });

    await tester.pumpWidget(buildApp(api: api));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bookmark_3017620422003')));
    await tester.pump();

    expect(find.text('Please log in to save products.'), findsOneWidget);
    expect(requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('logged in user toggles bookmark and scans barcode to detail', (
    tester,
  ) async {
    final api = ProductApi((method, path, {queryParameters, body}) async {
      if (path.endsWith('/bookmark/')) {
        return {'saved': true, 'message': 'Saved Oat Milk.'};
      }
      if (path.contains('/lookup/')) {
        return {'barcode': '3017620422003', 'name': 'Scanned Oat Milk'};
      }
      return {
        'count': 1,
        'results': [
          {'barcode': '3017620422003', 'name': 'Oat Milk', 'is_saved': false},
        ],
      };
    });

    await tester.pumpWidget(
      buildApp(
        api: api,
        authState: _FakeAuthState(token: 'valid-token'),
        onScanBarcode: (_) async => '3017620422003',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bookmark_3017620422003')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.bookmark), findsOneWidget);
    expect(find.text('Saved Oat Milk.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('discover_scan_button')));
    await tester.pumpAndSettle();

    expect(find.text('Detail: Scanned Oat Milk'), findsOneWidget);
  });
}
