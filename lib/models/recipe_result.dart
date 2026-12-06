import 'package:hef_mobile/models/recipe_discovery.dart';

class RecipeResult<R extends RecipeSummary> {
  const RecipeResult({
    required this.recipe,
    required this.description,
    required this.ingredients,
    required this.steps,
    required this.caloricBreakdown,
    required this.sourceUrl,
    this.instructions = '',
  });

  factory RecipeResult.fromJson(Map<String, dynamic> json, R recipe) {
    final nutrition = json['nutrition'] as Map<String, dynamic>?;
    final breakdown = nutrition?['caloric_breakdown'] as Map<String, dynamic>?;
    final source = Uri.tryParse(json['source_url'] as String? ?? '');
    return RecipeResult(
      recipe: recipe,
      instructions: json['instructions'] as String? ?? '',
      description: json['description'] as String? ?? '',
      ingredients: [
        for (final item in json['ingredient_items'] as List<dynamic>? ?? [])
          RecipeIngredient.fromJson(item as Map<String, dynamic>),
      ],
      steps: (json['instruction_steps'] as List<dynamic>? ?? []).cast<String>(),
      caloricBreakdown: [
        for (final (key, label) in [
          ('carbs', 'Carbs'),
          ('protein', 'Protein'),
          ('fat', 'Fat'),
        ])
          if (breakdown?[key] case final num value
              when value.isFinite && value > 0)
            (label: label, percent: value),
      ],
      sourceUrl:
          source != null &&
              source.host.isNotEmpty &&
              (source.scheme == 'http' || source.scheme == 'https')
          ? source
          : null,
    );
  }

  final R recipe;
  final String instructions;
  final String description;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final List<({String label, num percent})> caloricBreakdown;
  final Uri? sourceUrl;
}

class RecipeIngredient {
  const RecipeIngredient({required this.name, this.amount, this.unit});

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String? ?? '').trim();
    final original = (json['original'] as String? ?? '').trim();
    final grams = json['amount_g'];
    final amount = grams ?? json['amount'];
    return RecipeIngredient(
      name: name.isNotEmpty ? name : original,
      amount: amount is num ? amount : num.tryParse(amount?.toString() ?? ''),
      unit: grams != null ? 'g' : json['unit'] as String?,
    );
  }

  final String name;
  final num? amount;
  final String? unit;
}
