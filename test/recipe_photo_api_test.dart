import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final png = Uint8List.fromList([
    0x89,
    0x50,
    0x4e,
    0x47,
    0x0d,
    0x0a,
    0x1a,
    0x0a,
  ]);

  test('Photo upload uses multipart and private reads use the authorized local endpoint', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Token session');
        if (request.method == 'POST') {
          expect(request.url.path, '/api/v1/recipes/');
          expect(
            request.headers['Content-Type'],
            contains('multipart/form-data;'),
          );
          final body = latin1.decode(request.bodyBytes);
          expect(body, contains('name="ingredient_items"'));
          expect(body, contains('[{"name":"carrot","amount_g":"100.00"}]'));
          expect(body, contains('name="photo"; filename="recipe.png"'));
          expect(body.toLowerCase(), contains('content-type: image/png'));
          return http.Response(
            jsonEncode({
              'id': 17,
              'source': 'own',
              'title': 'Carrot soup',
              'servings': 2,
              'is_draft': true,
              'created_at': '2026-12-05T14:00:00+07:00',
              'image_url': 'http://localhost:8000/api/v1/recipes/17/photo/',
            }),
            201,
          );
        }
        expect(request.url.path, '/api/v1/recipes/17/photo/');
        return http.Response.bytes(
          png,
          200,
          headers: {'content-type': 'image/png'},
        );
      }),
    );

    final result = await client.saveAuthoredRecipe(
      token: 'session',
      input: const RecipeAuthorInput(
        title: 'Carrot soup',
        servings: 2,
        description: '',
        ingredients: [RecipeIngredientInput('carrot', '100.00')],
        instructions: '',
      ),
      analyze: false,
      photo: RecipePhotoUpload.fromBytes(png),
    );
    expect(result.recipe.imageUrl, contains('/photo/'));
    expect(await client.getSavedRecipePhoto(token: 'session', id: 17), png);
  });

  test('Unsupported files fail locally before an upload', () {
    expect(
      () => RecipePhotoUpload.fromBytes(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}
