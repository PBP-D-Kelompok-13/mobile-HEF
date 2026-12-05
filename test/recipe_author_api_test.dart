import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Create posts draft input and Edit patches the same recipe for analysis',
    () async {
      final api = ApiClient(
        client: MockClient((request) async {
          final creating = request.method == 'POST';
          expect(
            request.url.path,
            creating ? '/api/v1/recipes/' : '/api/v1/recipes/17/',
          );
          expect(request.headers['Authorization'], 'Token session');
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload['action'], creating ? 'draft' : 'analyze');
          expect(payload['title'], 'Puréed carrots');
          expect(
            payload['ingredient_items'],
            creating
                ? [
                    {'name': 'carrot', 'amount_g': '100.00'},
                  ]
                : null,
          );
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'id': 17,
                'source': 'own',
                'title': 'Puréed carrots',
                'servings': 2,
                'is_draft': creating,
                'created_at': '2026-12-05T14:00:00+07:00',
                'nutrition': {'nutrients': []},
              }),
            ),
            creating ? 201 : 200,
          );
        }),
      );

      final draft = await api.saveAuthoredRecipe(
        token: 'session',
        input: const RecipeAuthorInput(
          title: 'Puréed carrots',
          servings: 2,
          description: '',
          ingredients: [RecipeIngredientInput('carrot', '100.00')],
          instructions: 'Simmer.',
        ),
        analyze: false,
      );
      final analyzed = await api.saveAuthoredRecipe(
        token: 'session',
        id: draft.recipe.id,
        input: const RecipeAuthorInput(
          title: 'Puréed carrots',
          servings: 2,
          description: '',
          ingredients: null,
          instructions: 'Simmer.',
        ),
        analyze: true,
      );
      expect(draft.recipe.isDraft, isTrue);
      expect(analyzed.recipe.isDraft, isFalse);
    },
  );

  test(
    'Ingredient weights accept decimal comma and reject unsupported precision',
    () {
      expect(RecipeIngredientInput.isValidWeight('1,25'), isTrue);
      expect(RecipeIngredientInput.isValidWeight('10000'), isTrue);
      expect(RecipeIngredientInput.isValidWeight('1.005'), isFalse);
      expect(RecipeIngredientInput.isValidWeight('0'), isFalse);
    },
  );
  test(
    'Ingredient suggestions avoid short queries and send the account token',
    () async {
      var requests = 0;
      final api = ApiClient(
        client: MockClient((request) async {
          requests++;
          expect(request.url.path, '/api/v1/recipes/ingredient-suggestions/');
          expect(request.url.queryParameters['query'], 'café');
          expect(request.headers['Authorization'], 'Token session');
          return http.Response.bytes(
            utf8.encode('{"results":[{"name":"Café powder"}]}'),
            200,
          );
        }),
      );
      expect(
        await api.suggestRecipeIngredients(token: 'session', query: ' x '),
        isEmpty,
      );
      expect(
        await api.suggestRecipeIngredients(token: 'session', query: ' café '),
        ['Café powder'],
      );
      expect(requests, 1);
    },
  );
}
