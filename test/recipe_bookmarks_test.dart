import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/recipe_bookmarks.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'a pending toggle ignores duplicates and stale search snapshots',
    () async {
      final server = Completer<http.Response>();
      var requests = 0;
      final client = ApiClient(
        client: MockClient((request) {
          requests++;
          return server.future;
        }),
      );
      final bookmarks = RecipeBookmarks(client, 'session');
      addTearDown(bookmarks.dispose);
      final oldRevision = bookmarks.revision;

      final first = bookmarks.toggle(_recipe);
      await bookmarks.toggle(_recipe);
      expect(bookmarks.isPending(_recipe.spoonacularId), isTrue);
      server.complete(http.Response('{"id":15}', 201));
      await first;
      expect(requests, 1);

      bookmarks.synchronize([_recipe], oldRevision);
      expect(bookmarks.savedIdFor(_recipe), 15);
      expect(bookmarks.isPending(_recipe.spoonacularId), isFalse);
      bookmarks.synchronize([_recipe], bookmarks.revision);
      expect(bookmarks.savedIdFor(_recipe), isNull);
    },
  );

  test(
    'failed save keeps the prior bookmark state and permits retry',
    () async {
      var requests = 0;
      final client = ApiClient(
        client: MockClient((request) async {
          requests++;
          if (requests == 1) {
            return http.Response('{"detail":"Unavailable"}', 502);
          }
          return http.Response('{"id":15}', 200);
        }),
      );
      final bookmarks = RecipeBookmarks(client, 'session');
      addTearDown(bookmarks.dispose);
      await expectLater(
        bookmarks.toggle(_recipe),
        throwsA(isA<ApiException>()),
      );
      expect(bookmarks.savedIdFor(_recipe), isNull);
      expect(bookmarks.isPending(_recipe.spoonacularId), isFalse);
      await bookmarks.toggle(_recipe);
      expect(bookmarks.savedIdFor(_recipe), 15);
    },
  );
}

const _recipe = DiscoveredRecipe(
  spoonacularId: 7,
  title: 'Soup',
  category: 'Recipe',
  servings: 2,
  readyInMinutes: null,
  healthScore: null,
  diets: [],
  imageUrl: null,
  savedId: null,
  nutrients: [],
);
