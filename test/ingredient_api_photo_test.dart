import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/services/ingredient_api.dart';

Map<String, dynamic> _json({int id = 1}) => {
  'id': id,
  'name': 'Milk',
  'category': 'Dairy & Eggs',
  'quantity': '1 pcs',
  'expiration_date': '2027-04-03',
  'image': 'http://localhost:8000/media/ingredients/milk.png',
  'created_at': '2026-12-01T10:00:00Z',
};

void main() {
  final photo = IngredientPhoto(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'milk.png',
    subtype: 'png',
  );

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

  late List<String> jsonCalls;
  late List<Map<String, Object?>> uploadCalls;
  late List<Object?> jsonBodies;
  late IngredientApi api;

  setUp(() {
    jsonCalls = [];
    uploadCalls = [];
    jsonBodies = [];
    api = IngredientApi(
      (String method, String path, {Object? body}) async {
        jsonCalls.add('$method $path');
        jsonBodies.add(body);
        return _json();
      },
      upload:
          (
            String method,
            String path, {
            required Map<String, String> fields,
            required IngredientPhoto photo,
          }) async {
            uploadCalls.add({
              'method': method,
              'path': path,
              'fields': fields,
              'photo': photo,
            });
            return _json(id: 7);
          },
    );
  });

  test('create with a photo uses the multipart transport', () async {
    final created = await api.create(input(photo: photo));

    expect(jsonCalls, isEmpty);
    expect(uploadCalls.single['method'], 'POST');
    expect(uploadCalls.single['path'], IngredientApi.basePath);
    expect(uploadCalls.single['fields'], input().toFields());
    expect(uploadCalls.single['photo'], same(photo));
    expect(created.id, 7);
    expect(created.imageUrl, contains('milk.png'));
  });

  test('update with a photo PUTs multipart to the detail path', () async {
    await api.update(5, input(photo: photo));

    expect(jsonCalls, isEmpty);
    expect(uploadCalls.single['method'], 'PUT');
    expect(uploadCalls.single['path'], '${IngredientApi.basePath}5/');
  });

  test('without a photo it still sends JSON', () async {
    await api.create(input());

    expect(uploadCalls, isEmpty);
    expect(jsonCalls.single, 'POST ${IngredientApi.basePath}');
    expect(jsonBodies.single, input().toJson());
  });

  test('removing the photo sends image null as JSON', () async {
    await api.update(5, input(removePhoto: true));

    expect(uploadCalls, isEmpty);
    expect(jsonCalls.single, 'PUT ${IngredientApi.basePath}5/');
    final body = jsonBodies.single as Map<String, dynamic>;
    expect(body.containsKey('image'), isTrue);
    expect(body['image'], isNull);
  });

  test('a photo without an upload transport is an error', () async {
    final noUpload = IngredientApi(
      (String method, String path, {Object? body}) async => _json(),
    );

    expect(
      noUpload.create(input(photo: photo)),
      throwsA(isA<IngredientApiException>()),
    );
  });
}
