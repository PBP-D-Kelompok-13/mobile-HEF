import 'package:hef_mobile/models/recipe_discovery.dart';

enum SavedRecipeSource { own, spoonacular }

class SavedRecipeSummary {
  const SavedRecipeSummary({
    required this.id,
    required this.source,
    required this.title,
    required this.servings,
    required this.readyInMinutes,
    required this.healthScore,
    required this.diets,
    required this.nutrients,
    required this.imageUrl,
    required this.isDraft,
    required this.createdAt,
  });

  factory SavedRecipeSummary.fromJson(Map<String, dynamic> json) {
    return SavedRecipeSummary(
      id: json['id'] as int,
      source: SavedRecipeSource.values.byName(json['source'] as String),
      title: json['title'] as String,
      servings: json['servings'] as int,
      readyInMinutes: json['ready_in_minutes'] as int?,
      healthScore: json['health_score'] as num?,
      diets: (json['diets'] as List<dynamic>? ?? const []).cast<String>(),
      nutrients: decodeRecipeNutrients(json),
      imageUrl: json['image_url'] as String?,
      isDraft: json['is_draft'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int id;
  final SavedRecipeSource source;
  final String title;
  final int servings;
  final int? readyInMinutes;
  final num? healthScore;
  final List<String> diets;
  final List<RecipeNutrient> nutrients;
  final String? imageUrl;
  final bool isDraft;
  final DateTime createdAt;
}

class SavedRecipeResults {
  const SavedRecipeResults(this.recipes, this.count, this.nextOffset);

  factory SavedRecipeResults.fromJson(Map<String, dynamic> json) {
    final next = Uri.tryParse(json['next'] as String? ?? '');
    return SavedRecipeResults(
      [
        for (final item in json['results'] as List<dynamic>)
          SavedRecipeSummary.fromJson(item as Map<String, dynamic>),
      ],
      json['count'] as int,
      int.tryParse(next?.queryParameters['offset'] ?? ''),
    );
  }

  final List<SavedRecipeSummary> recipes;
  final int count;
  final int? nextOffset;
}
