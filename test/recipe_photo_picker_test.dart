import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/widgets/recipe_author_form.dart';
import 'package:hef_mobile/widgets/recipe_photo_picker.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'A pending photo selection disables saving until the file is ready',
    (tester) async {
      final file = Completer<XFile?>();
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a1M8AAAAASUVORK5CYII=',
      );
      RecipePhotoUpload? selected;
      tester.view.physicalSize = const Size(390, 1900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var preparing = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (_, setState) => RecipeAuthorForm(
                  preparingPhoto: preparing,
                  photo: RecipePhotoPicker(
                    selected: selected,
                    onPicked: (photo) => setState(() => selected = photo),
                    onRemove: () => setState(() => selected = null),
                    onPreparingChanged: (value) =>
                        setState(() => preparing = value),
                    pickFile: () => file.future,
                  ),
                  onSubmit: (_, _) async {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Upload a photo'));
      await tester.pump();
      final save = find.widgetWithText(FilledButton, 'Save as draft');
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      file.complete(
        XFile.fromData(
          Uint8List.fromList(png),
          name: 'carrots.png',
          path: 'carrots.png',
        ),
      );
      await tester.pumpAndSettle();
      expect(selected?.subtype, 'png');
      expect(
        find.textContaining('carrots.png · Ready to upload'),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);

      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      expect(selected, isNull);
      expect(find.text('Upload a photo'), findsOneWidget);
    },
  );
}
