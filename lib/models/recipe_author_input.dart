class RecipeIngredientInput {
  const RecipeIngredientInput(this.name, this.weightGrams);

  final String name;
  final String weightGrams;

  Map<String, String> toJson() => {'name': name, 'amount_g': weightGrams};

  static bool isValidWeight(String value) {
    if (!RegExp(r'^\d+(?:[.,]\d{1,2})?$').hasMatch(value.trim())) return false;
    final amount = double.parse(value.trim().replaceAll(',', '.'));
    return amount >= 0.01 && amount <= 10000;
  }
}

class RecipeAuthorInput {
  const RecipeAuthorInput({
    required this.title,
    required this.servings,
    required this.description,
    required this.ingredients,
    required this.instructions,
  });

  final String title;
  final int servings;
  final String description;
  final List<RecipeIngredientInput>? ingredients;
  final String instructions;

  Map<String, Object> toJson({required bool analyze}) => {
    'title': title,
    'servings': servings,
    'description': description,
    if (ingredients case final items?)
      'ingredient_items': [for (final item in items) item.toJson()],
    'instructions': instructions,
    'action': analyze ? 'analyze' : 'draft',
  };
}
