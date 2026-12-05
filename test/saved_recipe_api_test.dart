import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Saved reads owned recipes with search, order and paging', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/recipes/');
        expect(request.url.queryParameters, {
          'query': 'soup',
          'source': 'own',
          'sort': 'title',
          'limit': '3',
          'offset': '3',
        });
        expect(request.headers['Authorization'], 'Token session');
        return http.Response(
          jsonEncode({
            'count': 8,
            'next': 'http://localhost:8000/api/v1/recipes/?offset=6',
            'results': [
              {
                'id': 17,
                'source': 'own',
                'title': 'Carrot Soup',
                'servings': 2,
                'is_draft': true,
                'created_at': '2026-12-05T14:00:00+07:00',
                'nutrition': {'nutrients': []},
              },
            ],
          }),
          200,
        );
      }),
    );

    final result = await api.listSavedRecipes(
      token: 'session',
      source: SavedRecipeSource.own,
      query: 'soup',
      sort: 'title',
      offset: 3,
    );
    expect(result.count, 8);
    expect(result.nextOffset, 6);
    expect(result.recipes.single.id, 17);
    expect(result.recipes.single.isDraft, isTrue);
  });
  test(
    'Saved detail uses the local ID and parses authored ingredient weights',
    () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/recipes/17/');
          return http.Response(
            jsonEncode({
              'id': 17,
              'source': 'own',
              'title': 'Carrot Soup',
              'servings': 2,
              'is_draft': true,
              'created_at': '2026-12-05T14:00:00+07:00',
              'ingredient_items': [
                {'name': 'Carrot', 'amount_g': '250.00'},
              ],
              'instructions': 'Chop.\nSimmer.',
              'instruction_steps': ['Chop.', 'Simmer.'],
            }),
            200,
          );
        }),
      );
      final detail = await api.getSavedRecipe(token: 'session', id: 17);
      expect(detail.recipe.id, 17);
      expect(detail.instructions, 'Chop.\nSimmer.');
      expect(detail.ingredients.single.amount, 250);
      expect(detail.ingredients.single.unit, 'g');
    },
  );
}
