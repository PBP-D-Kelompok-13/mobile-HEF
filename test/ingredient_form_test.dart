import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/widgets/ingredient_form.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    Ingredient? initial,
    String submitLabel = 'Add',
    required Future<void> Function(IngredientInput) onSubmit,
    VoidCallback? onCancel,
  }) {
    useTallScreen(tester);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IngredientForm(
              initial: initial,
              submitLabel: submitLabel,
              onSubmit: onSubmit,
              onCancel: onCancel ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows validation errors and does not submit empty form', (
    tester,
  ) async {
    var submitted = 0;
    await pumpForm(tester, onSubmit: (_) async => submitted++);

    await tester.tap(find.byKey(const Key('ingredient_submit_button')));
    await tester.pump();

    expect(find.text('Please enter an ingredient name'), findsOneWidget);
    expect(find.text('Please choose a category'), findsOneWidget);
    expect(find.text('Please enter a quantity'), findsOneWidget);
    expect(find.text('Please choose an expiration date'), findsOneWidget);
    expect(submitted, 0);
  });

  testWidgets('submits trimmed input once all fields are filled', (
    tester,
  ) async {
    IngredientInput? received;
    await pumpForm(tester, onSubmit: (input) async => received = input);

    await tester.enterText(
      find.byKey(const Key('ingredient_name_field')),
      '  Spinach ',
    );
    await tester.tap(find.byKey(const Key('ingredient_category_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vegetables').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('ingredient_quantity_field')),
      '2 bunches',
    );
    await tester.tap(find.byKey(const Key('ingredient_date_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('ingredient_submit_button')));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    expect(received, isNotNull);
    expect(received!.name, 'Spinach');
    expect(received!.category, 'Vegetables');
    expect(received!.quantity, '2 bunches');
    expect(received!.expirationDate, DateTime(now.year, now.month, now.day));
  });

  testWidgets('edit mode is prefilled', (tester) async {
    await pumpForm(
      tester,
      submitLabel: 'Edit',
      initial: Ingredient(
        id: 1,
        name: 'Milk',
        category: 'Dairy & Eggs',
        quantity: '1 pcs',
        expirationDate: DateTime(2027, 4, 3),
      ),
      onSubmit: (_) async {},
    );

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Dairy & Eggs'), findsOneWidget);
    expect(find.text('1 pcs'), findsOneWidget);
    expect(find.text('03/04/2027'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
  });

  testWidgets('prefilled form submits without changes', (tester) async {
    IngredientInput? received;
    await pumpForm(
      tester,
      initial: Ingredient(
        id: 1,
        name: 'Milk',
        category: 'Dairy & Eggs',
        quantity: '1 pcs',
        expirationDate: DateTime(2027, 4, 3),
      ),
      onSubmit: (input) async => received = input,
    );

    await tester.tap(find.byKey(const Key('ingredient_submit_button')));
    await tester.pumpAndSettle();

    expect(received?.toJson(), {
      'name': 'Milk',
      'category': 'Dairy & Eggs',
      'quantity': '1 pcs',
      'expiration_date': '2027-04-03',
    });
  });

  testWidgets('Cancel calls onCancel', (tester) async {
    var cancelled = 0;
    await pumpForm(tester, onSubmit: (_) async {}, onCancel: () => cancelled++);

    await tester.tap(find.byKey(const Key('ingredient_cancel_button')));

    expect(cancelled, 1);
  });
}
