import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/pages/ingredients_page.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _item(int id, String name, String category) => {
  'id': id,
  'name': name,
  'category': category,
  'quantity': '1',
  // Far in the future so the label stays stable: "Expires: 15 Jan 2099".
  'expiration_date': '2099-01-15',
  'image': null,
  'created_at': '2026-12-01T10:00:00Z',
};

class _FakeBackend {
  _FakeBackend(this.items);

  final List<Map<String, dynamic>> items;
  final List<String> calls = [];
  bool failing = false;

  Future<Object?> call(String method, String path, {Object? body}) async {
    calls.add('$method $path');
    if (failing) throw Exception('boom');
    if (method == 'GET') return List<Map<String, dynamic>>.of(items);
    if (method == 'DELETE') {
      final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
      items.removeWhere((i) => i['id'] == id);
    }
    return null;
  }
}

void main() {
  late _FakeBackend backend;

  setUp(() {
    backend = _FakeBackend([
      _item(1, 'Lettuce', 'Vegetables'),
      _item(2, 'Chicken Eggs', 'Dairy & Eggs'),
      _item(3, 'Milk', 'Dairy & Eggs'),
    ]);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Provider<IngredientApi>.value(
        value: IngredientApi(backend.call),
        child: MaterialApp(
          routes: {
            '/': (_) => const IngredientsPage(),
            AppRoutes.ingredientForm: (_) =>
                const Scaffold(body: Text('FORM STUB')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the ingredients from the API', (tester) async {
    await pumpPage(tester);

    expect(find.text('Food Inventory'), findsOneWidget);
    expect(find.text('Lettuce'), findsOneWidget);
    expect(find.text('Chicken Eggs'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Expires: 15 Jan 2099'), findsNWidgets(3));
  });

  testWidgets('shows an empty state', (tester) async {
    backend.items.clear();
    await pumpPage(tester);

    expect(find.textContaining('No ingredients yet'), findsOneWidget);
  });

  testWidgets('search filters by name', (tester) async {
    await pumpPage(tester);

    await tester.enterText(
      find.byKey(const Key('ingredient_search_field')),
      'milk',
    );
    await tester.pump();

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Lettuce'), findsNothing);
    expect(find.text('Chicken Eggs'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('ingredient_search_field')),
      'zzz',
    );
    await tester.pump();

    expect(find.text('No ingredients match your search.'), findsOneWidget);
  });

  testWidgets('category filter narrows the list', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('ingredient_category_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dairy & Eggs').last);
    await tester.pumpAndSettle();

    expect(find.text('Lettuce'), findsNothing);
    expect(find.text('Chicken Eggs'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation, then removes the item', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('ingredient_delete_3')));
    await tester.pumpAndSettle();
    expect(find.text('Delete ingredient?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_delete_button')));
    await tester.pumpAndSettle();

    expect(backend.calls, contains('DELETE ${IngredientApi.basePath}3/'));
    expect(find.byKey(const Key('ingredient_card_3')), findsNothing);
    expect(find.text('Milk deleted'), findsOneWidget);
  });

  testWidgets('cancelling the dialog keeps the item', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('ingredient_delete_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel_delete_button')));
    await tester.pumpAndSettle();

    expect(backend.calls.where((c) => c.startsWith('DELETE')), isEmpty);
    expect(find.byKey(const Key('ingredient_card_3')), findsOneWidget);
  });

  testWidgets('Add Ingredient opens the form route', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('add_ingredient_button')));
    await tester.pumpAndSettle();

    expect(find.text('FORM STUB'), findsOneWidget);
  });

  testWidgets('shows an error and recovers on retry', (tester) async {
    backend.failing = true;
    await pumpPage(tester);

    expect(find.text('Could not load your ingredients.'), findsOneWidget);

    backend.failing = false;
    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();

    expect(find.text('Lettuce'), findsOneWidget);
  });
}
