import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/widgets/ingredient_form.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final newPhoto = IngredientPhoto(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'new.png',
    subtype: 'png',
  );

  Ingredient ingredient({String? imageUrl}) => Ingredient(
    id: 1,
    name: 'Milk',
    category: 'Dairy & Eggs',
    quantity: '1 pcs',
    expirationDate: DateTime(2027, 4, 3),
    imageUrl: imageUrl,
  );

  Future<void> pumpForm(
    WidgetTester tester, {
    required Ingredient initial,
    required Future<void> Function(IngredientInput) onSubmit,
  }) {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IngredientForm(
              initial: initial,
              submitLabel: 'Edit',
              onSubmit: onSubmit,
              onCancel: () {},
              pickPhoto: () async => newPhoto,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('ingredient_submit_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the photo section', (tester) async {
    await pumpForm(tester, initial: ingredient(), onSubmit: (_) async {});

    expect(find.text('Photo (optional)'), findsOneWidget);
    expect(find.text('Choose Photo'), findsOneWidget);
  });

  testWidgets('submits without a photo by default', (tester) async {
    IngredientInput? received;
    await pumpForm(
      tester,
      initial: ingredient(),
      onSubmit: (input) async => received = input,
    );

    await submit(tester);

    expect(received?.photo, isNull);
    expect(received?.removePhoto, isFalse);
  });

  testWidgets('a chosen photo is included in the submitted input', (
    tester,
  ) async {
    IngredientInput? received;
    await pumpForm(
      tester,
      initial: ingredient(),
      onSubmit: (input) async => received = input,
    );

    await tester.tap(find.byKey(const Key('ingredient_photo_choose_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ingredient_photo_preview')), findsOneWidget);

    await submit(tester);

    expect(received?.photo, same(newPhoto));
    expect(received?.removePhoto, isFalse);
  });

  testWidgets('removing the existing photo sets removePhoto', (tester) async {
    IngredientInput? received;
    await pumpForm(
      tester,
      initial: ingredient(imageUrl: 'https://example.com/milk.png'),
      onSubmit: (input) async => received = input,
    );

    await tester.tap(find.byKey(const Key('ingredient_photo_remove_button')));
    await tester.pumpAndSettle();
    expect(find.text('Choose Photo'), findsOneWidget);

    await submit(tester);

    expect(received?.photo, isNull);
    expect(received?.removePhoto, isTrue);
  });

  testWidgets('choosing a new photo after removing keeps the new photo', (
    tester,
  ) async {
    IngredientInput? received;
    await pumpForm(
      tester,
      initial: ingredient(imageUrl: 'https://example.com/milk.png'),
      onSubmit: (input) async => received = input,
    );

    await tester.tap(find.byKey(const Key('ingredient_photo_remove_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ingredient_photo_choose_button')));
    await tester.pumpAndSettle();
    await submit(tester);

    expect(received?.photo, same(newPhoto));
    expect(received?.removePhoto, isFalse);
  });
}
