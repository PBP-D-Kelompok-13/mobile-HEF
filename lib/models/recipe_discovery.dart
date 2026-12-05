class RecipeSearchResult {
  const RecipeSearchResult({
    required this.count,
    required this.nextOffset,
    required this.recipes,
  });

  factory RecipeSearchResult.fromJson(Map<String, dynamic> json) {
    return RecipeSearchResult(
      count: json['count'] as int,
      nextOffset: json['next_offset'] as int?,
      recipes: (json['results'] as List<dynamic>)
          .map(
            (item) => DiscoveredRecipe.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  final int count;
  final int? nextOffset;
  final List<DiscoveredRecipe> recipes;
}

abstract class RecipeSummary {
  const RecipeSummary({
    required this.title,
    required this.servings,
    required this.readyInMinutes,
    required this.healthScore,
    required this.diets,
    required this.imageUrl,
    required this.nutrients,
  });

  final String title;
  final int servings;
  final int? readyInMinutes;
  final num? healthScore;
  final List<String> diets;
  final String? imageUrl;
  final List<RecipeNutrient> nutrients;

  RecipeNutrient? nutrient(String name) {
    for (final nutrient in nutrients) {
      if (nutrient.name.toLowerCase() == name.toLowerCase()) return nutrient;
    }
    return null;
  }
}

class DiscoveredRecipe extends RecipeSummary {
  const DiscoveredRecipe({
    required this.spoonacularId,
    required super.title,
    required this.category,
    required super.servings,
    required super.readyInMinutes,
    required super.healthScore,
    required super.diets,
    required super.imageUrl,
    required this.savedId,
    required super.nutrients,
  });

  factory DiscoveredRecipe.fromJson(Map<String, dynamic> json) {
    return DiscoveredRecipe(
      spoonacularId: json['spoonacular_id'] as int,
      title: json['title'] as String,
      category: json['category'] as String,
      servings: json['servings'] as int,
      readyInMinutes: json['ready_in_minutes'] as int?,
      healthScore: json['health_score'] as num?,
      diets: (json['diets'] as List<dynamic>).cast<String>(),
      imageUrl: json['image_url'] as String?,
      savedId: json['saved_id'] as int?,
      nutrients: decodeRecipeNutrients(json),
    );
  }

  final int spoonacularId;
  final String category;
  final int? savedId;
}

class RecipeNutrient {
  const RecipeNutrient(this.name, this.amount, this.unit);

  final String name;
  final num amount;
  final String unit;
}

List<RecipeNutrient> decodeRecipeNutrients(Map<String, dynamic> json) {
  final nutrition = json['nutrition'] as Map<String, dynamic>?;
  final entries = nutrition?['nutrients'] as List<dynamic>? ?? const [];
  return [
    for (final entry in entries)
      if (entry case {'name': final String name, 'amount': final num amount})
        RecipeNutrient(name, amount, (entry['unit'] as String?) ?? ''),
  ];
}
