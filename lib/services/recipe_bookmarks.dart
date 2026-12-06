import 'package:flutter/foundation.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/services/api_client.dart';

class RecipeBookmarks extends ChangeNotifier {
  RecipeBookmarks(this._api, this._token);

  final ApiClient _api;
  final String _token;
  final _savedIds = <int, int?>{};
  final _pending = <int>{};
  int _revision = 0;
  bool _disposed = false;

  int get revision => _revision;

  int? savedIdFor(DiscoveredRecipe recipe) =>
      _savedIds.containsKey(recipe.spoonacularId)
      ? _savedIds[recipe.spoonacularId]
      : recipe.savedId;

  bool isPending(int spoonacularId) => _pending.contains(spoonacularId);

  void synchronize(Iterable<DiscoveredRecipe> recipes, int revision) {
    if (_disposed || revision != _revision) return;
    for (final recipe in recipes) {
      if (!isPending(recipe.spoonacularId)) {
        _savedIds[recipe.spoonacularId] = recipe.savedId;
      }
    }
    notifyListeners();
  }

  Future<void> toggle(DiscoveredRecipe recipe) async {
    final id = recipe.spoonacularId;
    if (_disposed || !_pending.add(id)) return;
    notifyListeners();
    try {
      final savedId = savedIdFor(recipe);
      if (savedId == null) {
        _savedIds[id] = await _api.saveSpoonacularRecipe(
          token: _token,
          spoonacularId: id,
        );
      } else {
        try {
          await _api.removeRecipeBookmark(token: _token, savedId: savedId);
        } on ApiException catch (error) {
          if (error.statusCode != 404) rethrow;
        }
        _savedIds[id] = null;
      }
      _revision++;
    } finally {
      _pending.remove(id);
      if (!_disposed) notifyListeners();
    }
  }

  void markRemoved(int spoonacularId) {
    if (_disposed) return;
    _savedIds[spoonacularId] = null;
    _revision++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

String recipeBookmarkError(Object error) => switch (error) {
  ApiException(statusCode: 401) => 'Please sign in to manage recipe bookmarks.',
  ApiException(statusCode: 502) =>
    'Spoonacular is unavailable. Try again shortly.',
  ApiException() => error.userMessage,
  _ => 'Could not update the bookmark. Check your connection and try again.',
};
