import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Discover sends token and filters and decodes DRF nutrition', () async {
    final client = ApiClient(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/recipes/discover/');
        expect(request.headers['Authorization'], 'Token local-session');
        expect(request.url.queryParameters, {
          'query': 'café & soupe',
          'diet': 'gluten free',
          'max_ready_time': '30',
          'sort': 'time',
          'offset': '6',
        });
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 15,
              'next_offset': 12,
              'results': [
                {
                  'spoonacular_id': 10,
                  'title': 'Soupe de légumes',
                  'category': 'French',
                  'servings': 4,
                  'ready_in_minutes': 25,
                  'health_score': 78.5,
                  'diets': ['gluten free'],
                  'image_url': null,
                  'saved_id': 26,
                  'nutrition': {
                    'nutrients': [
                      {'name': 'Calories', 'amount': 280, 'unit': 'kcal'},
                      {'name': 'Protein', 'amount': 8.5, 'unit': 'g'},
                      {'name': 'Fiber', 'amount': null, 'unit': 'g'},
                    ],
                  },
                },
              ],
            }),
          ),
          200,
        );
      }),
    );

    final result = await client.discoverRecipes(
      token: 'local-session',
      query: 'café & soupe',
      diet: 'gluten free',
      maxReadyTime: 30,
      sort: 'time',
      offset: 6,
    );
    expect(result.count, 15);
    expect(result.nextOffset, 12);
    final recipe = result.recipes.single;
    expect(recipe.title, 'Soupe de légumes');
    expect(recipe.savedId, 26);
    expect(recipe.healthScore, 78.5);
    expect(recipe.nutrient('protein')?.amount, 8.5);
    expect(recipe.nutrient('fiber'), isNull);
  });

  test('Discover preserves DRF errors for the screen to handle', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.url.queryParameters, {'sort': 'popularity'});
        return http.Response('{"detail":"Too many attempts."}', 429);
      }),
    );

    await expectLater(
      client.discoverRecipes(token: 'local-session'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 429)),
    );
  });
}
