import 'package:hef_mobile/models/recipe_discovery.dart';

enum SavedRecipeSource { own, spoonacular }

class SavedRecipeSummary extends RecipeSummary {
  const SavedRecipeSummary({
    required this.id,
    required this.source,
    required super.title,
    required super.servings,
    required super.readyInMinutes,
    required super.healthScore,
    required super.diets,
    required super.nutrients,
    required super.imageUrl,
    required this.isDraft,
    required this.createdAt,
    this.spoonacularId,
  });

  factory SavedRecipeSummary.fromJson(Map<String, dynamic> json) {
    return SavedRecipeSummary(
      id: json['id'] as int,
      spoonacularId: json['spoonacular_id'] as int?,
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
  final int? spoonacularId;
  final SavedRecipeSource source;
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
