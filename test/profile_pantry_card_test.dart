import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:hef_mobile/widgets/profile_pantry_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _item(int id, String name, String date) => {
  'id': id,
  'name': name,
  'category': 'Vegetables',
  'quantity': '1',
  'expiration_date': date,
  'image': null,
  'created_at': '2026-12-01T10:00:00Z',
};

class _Backend {
  _Backend(this.items);

  List<Map<String, dynamic>> items;
  bool failing = false;
  int gets = 0;

  Future<Object?> call(String method, String path, {Object? body}) async {
    gets++;
    if (failing) throw Exception('boom');
    return List<Map<String, dynamic>>.of(items);
  }
}

void main() {
  late _Backend backend;

  setUp(() {
    // Deliberately unsorted; Dec 2099 dates keep labels stable.
    backend = _Backend([
      _item(1, 'Rice', '2099-12-15'),
      _item(2, 'Lettuce', '2099-12-02'),
      _item(3, 'Pasta', '2099-12-20'),
      _item(4, 'Eggs', '2099-12-03'),
      _item(5, 'Milk', '2099-12-10'),
    ]);
  });

  Future<void> pumpCard(WidgetTester tester) async {
    await tester.pumpWidget(
      Provider<IngredientApi>.value(
        value: IngredientApi(backend.call),
        child: MaterialApp(
          routes: {
            '/': (_) => const Scaffold(
              body: SingleChildScrollView(
                child: ProfilePantryCard(backgroundColor: Colors.amber),
              ),
            ),
            AppRoutes.ingredients: (context) => Scaffold(
              body: TextButton(
                key: const Key('stub_back'),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('INVENTORY STUB'),
              ),
            ),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the 3 soonest-expiring items, nearest first', (
    tester,
  ) async {
    await pumpCard(tester);

    expect(find.text('Your Pantry'), findsOneWidget);
    expect(find.text('Lettuce'), findsOneWidget);
    expect(find.text('Eggs'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Rice'), findsNothing);
    expect(find.text('Pasta'), findsNothing);

    final lettuce = tester.getTopLeft(find.text('Lettuce')).dy;
    final eggs = tester.getTopLeft(find.text('Eggs')).dy;
    final milk = tester.getTopLeft(find.text('Milk')).dy;
    expect(lettuce, lessThan(eggs));
    expect(eggs, lessThan(milk));
  });

  testWidgets('shows each expiration date', (tester) async {
    await pumpCard(tester);

    expect(find.text('Dec 02, 2099'), findsOneWidget);
    expect(find.text('Dec 03, 2099'), findsOneWidget);
    expect(find.text('Dec 10, 2099'), findsOneWidget);
  });

  testWidgets('shows fewer rows when the pantry has fewer than 3 items', (
    tester,
  ) async {
    backend.items = [_item(1, 'Rice', '2099-12-15')];
    await pumpCard(tester);

    expect(find.byKey(const Key('profile_pantry_item_1')), findsOneWidget);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.byKey(const Key('profile_pantry_item_2')), findsNothing);
  });

  testWidgets('shows an empty message', (tester) async {
    backend.items = [];
    await pumpCard(tester);

    expect(find.textContaining('Your pantry is empty'), findsOneWidget);
  });

  testWidgets('shows an error and recovers on retry', (tester) async {
    backend.failing = true;
    await pumpCard(tester);

    expect(find.text('Could not load your pantry.'), findsOneWidget);

    backend.failing = false;
    await tester.tap(find.byKey(const Key('profile_pantry_retry')));
    await tester.pumpAndSettle();

    expect(find.text('Lettuce'), findsOneWidget);
  });

  testWidgets('View all opens the inventory and refreshes on return', (
    tester,
  ) async {
    await pumpCard(tester);
    expect(backend.gets, 1);

    await tester.tap(find.byKey(const Key('profile_pantry_view_all')));
    await tester.pumpAndSettle();
    expect(find.text('INVENTORY STUB'), findsOneWidget);

    backend.items = [_item(9, 'Yogurt', '2099-12-01')];
    await tester.tap(find.byKey(const Key('stub_back')));
    await tester.pumpAndSettle();

    expect(backend.gets, 2);
    expect(find.text('Yogurt'), findsOneWidget);
    expect(find.text('Lettuce'), findsNothing);
  });
}
