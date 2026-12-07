import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/widgets/ingredient_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2026, 12, 7);

  Ingredient ingredient({String quantity = '10', DateTime? expirationDate}) {
    return Ingredient(
      id: 3,
      name: 'Chicken Eggs',
      category: 'Dairy & Eggs',
      quantity: quantity,
      expirationDate: expirationDate ?? DateTime(2026, 12, 14),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Ingredient item, {
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IngredientCard(
              ingredient: item,
              today: today,
              onEdit: onEdit ?? () {},
              onDelete: onDelete ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows name, category, quantity and expiry', (tester) async {
    await pump(tester, ingredient());

    expect(find.text('Chicken Eggs'), findsOneWidget);
    expect(find.text('Dairy & Eggs'), findsOneWidget);
    expect(find.text('Quantity: 10'), findsOneWidget);
    expect(find.text('Expires: in 7 days'), findsOneWidget);
  });

  testWidgets('shows a dash when quantity is empty', (tester) async {
    await pump(tester, ingredient(quantity: ''));

    expect(find.text('Quantity: -'), findsOneWidget);
  });

  testWidgets('shows an absolute date for far expiry', (tester) async {
    await pump(tester, ingredient(expirationDate: DateTime(2027, 1, 15)));

    expect(find.text('Expires: 15 Jan 2027'), findsOneWidget);
  });

  testWidgets('shows an expired label', (tester) async {
    await pump(tester, ingredient(expirationDate: DateTime(2026, 12, 4)));

    expect(find.text('Expired: 3 days ago'), findsOneWidget);
  });

  testWidgets('shows the placeholder icon without an image', (tester) async {
    await pump(tester, ingredient());

    expect(find.byIcon(Icons.category_outlined), findsOneWidget);
  });

  testWidgets('Edit and Delete invoke their callbacks', (tester) async {
    var edited = 0;
    var deleted = 0;
    await pump(
      tester,
      ingredient(),
      onEdit: () => edited++,
      onDelete: () => deleted++,
    );

    await tester.tap(find.byKey(const Key('ingredient_edit_3')));
    await tester.tap(find.byKey(const Key('ingredient_delete_3')));

    expect(edited, 1);
    expect(deleted, 1);
  });
}
