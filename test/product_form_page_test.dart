import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/pages/product_form_page.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  Widget buildApp({required ProductApi api, Product? product}) {
    return Provider<ProductApi>.value(
      value: api,
      child: MaterialApp(home: ProductFormPage(product: product)),
    );
  }

  testWidgets('rejects invalid barcode and empty name without calling API', (
    tester,
  ) async {
    var called = false;
    final api = ProductApi((method, path, {queryParameters, body}) async {
      called = true;
      return {};
    });

    await tester.pumpWidget(buildApp(api: api));
    await tester.enterText(
      find.byKey(const Key('product_barcode_field')),
      '12ab',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('product_form_submit')),
      300,
    );
    await tester.tap(find.byKey(const Key('product_form_submit')));
    await tester.pump();

    expect(find.text('Barcode must be 8-14 digits.'), findsOneWidget);
    expect(find.text('Product name is required.'), findsOneWidget);
    expect(called, isFalse);
  });

  testWidgets('submits valid create form via POST', (tester) async {
    String? sentMethod;
    Map<String, dynamic>? sentBody;
    final api = ProductApi((method, path, {queryParameters, body}) async {
      sentMethod = method;
      sentBody = body as Map<String, dynamic>?;
      return {'barcode': '2000000099999', 'name': 'Home Granola'};
    });

    await tester.pumpWidget(buildApp(api: api));
    await tester.enterText(
      find.byKey(const Key('product_barcode_field')),
      '2000000099999',
    );
    await tester.enterText(
      find.byKey(const Key('product_name_field')),
      'Home Granola',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('product_form_submit')),
      300,
    );
    await tester.tap(find.byKey(const Key('product_form_submit')));
    await tester.pumpAndSettle();

    expect(sentMethod, 'POST');
    expect(sentBody?['barcode'], '2000000099999');
    expect(sentBody?['name'], 'Home Granola');
  });

  testWidgets('edit mode disables barcode field and submits PATCH without barcode', (
    tester,
  ) async {
    String? sentMethod;
    String? sentPath;
    Map<String, dynamic>? sentBody;
    final api = ProductApi((method, path, {queryParameters, body}) async {
      sentMethod = method;
      sentPath = path;
      sentBody = body as Map<String, dynamic>?;
      return {'barcode': '2000000000004', 'name': 'New Name'};
    });
    const existing = Product(
      barcode: '2000000000004',
      name: 'Old Name',
      brand: 'BrandX',
      category: 'Snacks',
    );

    await tester.pumpWidget(buildApp(api: api, product: existing));

    final barcodeField = tester.widget<TextFormField>(
      find.byKey(const Key('product_barcode_field')),
    );
    expect(barcodeField.enabled, isFalse);

    await tester.enterText(
      find.byKey(const Key('product_name_field')),
      'New Name',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('product_form_submit')),
      300,
    );
    await tester.tap(find.byKey(const Key('product_form_submit')));
    await tester.pumpAndSettle();

    expect(sentMethod, 'PATCH');
    expect(sentPath, '/api/v1/products/2000000000004/');
    expect(sentBody?.containsKey('barcode'), isFalse);
    expect(sentBody?['name'], 'New Name');
  });
}
