import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/pages/product_detail_page.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeAuthState extends AuthState {
  _FakeAuthState({String? token}) : _fakeToken = token, super(ApiClient());

  final String? _fakeToken;

  @override
  String? get token => _fakeToken;

  @override
  bool get isLoggedIn => _fakeToken != null && _fakeToken.isNotEmpty;
}

Map<String, dynamic> _sampleProductJson({
  bool isSaved = false,
  bool canManage = false,
}) => {
  'barcode': '3017620422003',
  'name': 'Oat Milk Organic',
  'brand': 'GreenFields',
  'category': 'Beverages',
  'quantity': '1 L',
  'eco_grade': 'a',
  'nutri_grade': 'b',
  'nova_group': 2,
  'sugars_100g': 4.2,
  'sugars_level': 'low',
  'salt_100g': 0.1,
  'salt_level': 'low',
  'fat_100g': 1.5,
  'fat_level': 'moderate',
  'calories_100g': 46,
  'fiber_100g': 0.8,
  'co2_kg': 0.9,
  'co2_agriculture': 0.5,
  'co2_processing': 0.2,
  'co2_packaging': 0.1,
  'co2_transport': 0.1,
  'origin': 'Sweden',
  'packaging': 'Carton',
  'ingredients': 'Water, oats 10%, sea salt',
  'allergens': 'Oats',
  'is_saved': isSaved,
  'can_manage': canManage,
};

void main() {
  Widget buildApp({
    required ProductApi api,
    AuthState? authState,
    Product? product,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthState>.value(
          value: authState ?? _FakeAuthState(),
        ),
        Provider<ProductApi>.value(value: api),
      ],
      child: MaterialApp(
        home: ProductDetailPage(
          barcode: product?.barcode ?? '3017620422003',
          initialProduct: product,
        ),
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Login Page')),
          AppRoutes.productForm: (_) => const Scaffold(body: Text('Edit Form')),
        },
      ),
    );
  }

  testWidgets('guest sees scores and login gate without full breakdown', (
    tester,
  ) async {
    final api = ProductApi(
      (method, path, {queryParameters, body}) async => _sampleProductJson(),
    );

    await tester.pumpWidget(buildApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('Oat Milk Organic'), findsOneWidget);
    expect(find.text('Eco-Score'), findsOneWidget);
    expect(find.text('Nutri-Score'), findsOneWidget);
    expect(find.byKey(const Key('detail_login_cta')), findsOneWidget);
    expect(find.text('Water, oats 10%, sea salt'), findsNothing);
  });

  testWidgets('logged in user sees nutrition, CO2 lifecycle, and ingredients', (
    tester,
  ) async {
    final api = ProductApi(
      (method, path, {queryParameters, body}) async =>
          _sampleProductJson(isSaved: false, canManage: false),
    );

    await tester.pumpWidget(
      buildApp(
        api: api,
        authState: _FakeAuthState(token: 'tok'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('detail_login_cta')), findsNothing);
    expect(find.text('Nutrition Facts (per 100g)'), findsOneWidget);
    expect(find.textContaining('4.2 g'), findsOneWidget);
    expect(find.text('Growing'), findsOneWidget);
    expect(find.text('Water, oats 10%, sea salt'), findsOneWidget);
    expect(find.text('Oats'), findsOneWidget);
    expect(find.byKey(const Key('detail_edit_button')), findsNothing);
    expect(find.byKey(const Key('detail_delete_button')), findsNothing);
  });

  testWidgets('owner can edit and delete product with confirmation', (
    tester,
  ) async {
    var deleted = false;
    final api = ProductApi((method, path, {queryParameters, body}) async {
      if (method == 'DELETE') {
        deleted = true;
        return null;
      }
      return _sampleProductJson(canManage: true);
    });

    await tester.pumpWidget(
      buildApp(
        api: api,
        authState: _FakeAuthState(token: 'owner-token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('detail_edit_button')), findsOneWidget);
    expect(find.byKey(const Key('detail_delete_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('detail_delete_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_product')));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
  });

  testWidgets('logged in user can toggle bookmark from detail page', (
    tester,
  ) async {
    final api = ProductApi((method, path, {queryParameters, body}) async {
      if (path.endsWith('/bookmark/')) {
        return {'saved': true, 'message': 'Saved Oat Milk Organic.'};
      }
      return _sampleProductJson(isSaved: false);
    });

    await tester.pumpWidget(
      buildApp(
        api: api,
        authState: _FakeAuthState(token: 'tok'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('detail_bookmark_button')));
    await tester.pumpAndSettle();

    expect(find.text('Saved Oat Milk Organic.'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });
}
