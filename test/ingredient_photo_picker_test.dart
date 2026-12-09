import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/widgets/ingredient_photo_picker.dart';
import 'package:material_ui/material_ui.dart';

// 1x1 transparent PNG.
final Uint8List _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xFF, 0xFF, 0x3F,
  0x00, 0x05, 0xFE, 0x02, 0xFE, 0xA7, 0x35, 0x81, 0x84, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  final photo = IngredientPhoto(
    bytes: _png,
    fileName: 'milk.png',
    subtype: 'png',
  );

  Future<void> pump(
    WidgetTester tester, {
    IngredientPhoto? photo,
    String? existingImageUrl,
    PickIngredientPhoto? pickPhoto,
    ValueChanged<IngredientPhoto>? onPicked,
    VoidCallback? onRemoved,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IngredientPhotoPicker(
            photo: photo,
            existingImageUrl: existingImageUrl,
            pickPhoto: pickPhoto,
            onPicked: onPicked ?? (_) {},
            onRemoved: onRemoved ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets('empty state shows a placeholder and Choose Photo', (
    tester,
  ) async {
    await pump(tester);

    expect(
      find.byKey(const Key('ingredient_photo_placeholder')),
      findsOneWidget,
    );
    expect(find.text('Choose Photo'), findsOneWidget);
    expect(
      find.byKey(const Key('ingredient_photo_remove_button')),
      findsNothing,
    );
  });

  testWidgets('choosing a photo reports it', (tester) async {
    IngredientPhoto? picked;
    await pump(
      tester,
      pickPhoto: () async => photo,
      onPicked: (value) => picked = value,
    );

    await tester.tap(find.byKey(const Key('ingredient_photo_choose_button')));
    await tester.pumpAndSettle();

    expect(picked, same(photo));
  });

  testWidgets('cancelling the picker reports nothing', (tester) async {
    var picked = 0;
    await pump(tester, pickPhoto: () async => null, onPicked: (_) => picked++);

    await tester.tap(find.byKey(const Key('ingredient_photo_choose_button')));
    await tester.pumpAndSettle();

    expect(picked, 0);
  });

  testWidgets('a picker failure shows a message', (tester) async {
    await pump(tester, pickPhoto: () async => throw Exception('denied'));

    await tester.tap(find.byKey(const Key('ingredient_photo_choose_button')));
    await tester.pumpAndSettle();

    expect(find.text('Could not open the photo picker.'), findsOneWidget);
  });

  testWidgets('with a photo: preview, Change Photo and Remove Photo', (
    tester,
  ) async {
    var removed = 0;
    await pump(tester, photo: photo, onRemoved: () => removed++);

    expect(find.byKey(const Key('ingredient_photo_preview')), findsOneWidget);
    expect(find.text('Change Photo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('ingredient_photo_remove_button')));
    expect(removed, 1);
  });

  testWidgets('shows the existing image when there is no new photo', (
    tester,
  ) async {
    await pump(tester, existingImageUrl: 'https://example.com/milk.png');

    expect(find.byKey(const Key('ingredient_photo_preview')), findsOneWidget);
    expect(find.text('Change Photo'), findsOneWidget);
    expect(
      find.byKey(const Key('ingredient_photo_remove_button')),
      findsOneWidget,
    );
  });
}
