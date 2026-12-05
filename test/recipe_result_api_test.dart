import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Result reads ingredients, steps, optional nutrition and the source',
    () async {
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/recipes/spoonacular/26/');
          expect(request.headers['Authorization'], 'Token session');
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'spoonacular_id': 26,
                'title': 'Purée de carottes',
                'category': 'French',
                'servings': 2,
                'ready_in_minutes': 35,
                'health_score': 82,
                'diets': ['vegan'],
                'image_url': null,
                'saved_id': 8,
                'description': 'Carrot & ginger',
                'ingredient_items': [
                  {'name': 'carrot', 'amount': 200, 'unit': 'g'},
                ],
                'instruction_steps': ['Simmer.'],
                'nutrition': {
                  'caloric_breakdown': {
                    'carbs': 70,
                    'protein': null,
                    'fat': 30,
                  },
                  'nutrients': [
                    {'name': 'Calories', 'amount': 125, 'unit': 'kcal'},
                  ],
                },
                'source_url': 'https://example.com/recipe',
              }),
            ),
            200,
          );
        }),
      );
      final result = await client.getSpoonacularRecipe(
        token: 'session',
        spoonacularId: 26,
      );
      expect(result.recipe.title, 'Purée de carottes');
      expect(result.recipe.savedId, 8);
      expect(result.ingredients.single.amount, 200);
      expect(result.steps, ['Simmer.']);
      expect(result.caloricBreakdown, [
        (label: 'Carbs', percent: 70),
        (label: 'Fat', percent: 30),
      ]);
      expect(result.sourceUrl?.host, 'example.com');
    },
  );

  test(
    'Bookmark uses the saved recipe ID to remove a Spoonacular recipe',
    () async {
      final requests = <String>[];
      final client = ApiClient(
        client: MockClient((request) async {
          requests.add('${request.method} ${request.url.path}');
          expect(request.headers['Authorization'], 'Token session');
          if (request.method == 'POST') return http.Response('{"id":8}', 201);
          return http.Response('', 204);
        }),
      );
      final savedId = await client.saveSpoonacularRecipe(
        token: 'session',
        spoonacularId: 26,
      );
      await client.removeRecipeBookmark(token: 'session', savedId: savedId);
      expect(requests, [
        'POST /api/v1/recipes/spoonacular/26/save/',
        'DELETE /api/v1/recipes/8/',
      ]);
    },
  );
}
