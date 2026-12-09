import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';

void main() {
  IngredientInput input({IngredientPhoto? photo, bool removePhoto = false}) {
    return IngredientInput(
      name: 'Milk',
      category: 'Dairy & Eggs',
      quantity: '1 pcs',
      expirationDate: DateTime(2027, 4, 3),
      photo: photo,
      removePhoto: removePhoto,
    );
  }

  final photo = IngredientPhoto(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'milk.png',
    subtype: 'png',
  );

  group('IngredientPhoto.subtypeFor', () {
    test('prefers the MIME type', () {
      expect(IngredientPhoto.subtypeFor('x.bin', 'image/png'), 'png');
      expect(IngredientPhoto.subtypeFor('x.png', 'image/JPG'), 'jpeg');
    });

    test('falls back to the file extension', () {
      expect(IngredientPhoto.subtypeFor('photo.PNG'), 'png');
      expect(IngredientPhoto.subtypeFor('photo.JPG'), 'jpeg');
      expect(IngredientPhoto.subtypeFor('photo.webp', 'text/plain'), 'webp');
    });

    test('defaults to jpeg', () {
      expect(IngredientPhoto.subtypeFor('noextension'), 'jpeg');
      expect(IngredientPhoto.subtypeFor('trailingdot.'), 'jpeg');
    });
  });

  group('IngredientInput', () {
    test('toFields has only the four text fields', () {
      expect(input(photo: photo).toFields(), {
        'name': 'Milk',
        'category': 'Dairy & Eggs',
        'quantity': '1 pcs',
        'expiration_date': '2027-04-03',
      });
    });

    test('toJson leaves the image out by default', () {
      expect(input().toJson().containsKey('image'), isFalse);
    });

    test('toJson sends image null when removing the photo', () {
      final json = input(removePhoto: true).toJson();
      expect(json.containsKey('image'), isTrue);
      expect(json['image'], isNull);
    });

    test('removePhoto is ignored when a new photo is set', () {
      final json = input(photo: photo, removePhoto: true).toJson();
      expect(json.containsKey('image'), isFalse);
    });
  });
}
