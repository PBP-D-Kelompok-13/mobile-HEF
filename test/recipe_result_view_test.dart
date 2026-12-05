import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/widgets/recipe_result_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Result presents the recipe and uses provided bookmark actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (_, setState) => RecipeResultView(
                result: _result,
                isSaved: saved,
                bookmarkPending: false,
                onBookmark: () => setState(() => saved = !saved),
                onBack: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Quinoa Veggie Bowl'), findsOneWidget);
    expect(find.text('About this recipe'), findsOneWidget);
    await tester.tap(find.text('Save recipe'));
    await tester.pump();
    expect(find.text('Remove bookmark'), findsOneWidget);
    expect(find.text('82'), findsOneWidget);
    expect(find.text('Calories per serving'), findsOneWidget);
    expect(find.text('Carbs 56%'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Simmer the vegetables.'), 250);
    expect(find.text('Ingredients'), findsOneWidget);
    expect(find.text('200 g'), findsOneWidget);
    expect(find.text('to taste'), findsOneWidget);
    expect(find.text('View original recipe →'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

final _result = RecipeResult(
  recipe: const DiscoveredRecipe(
    spoonacularId: 29,
    title: 'Quinoa Veggie Bowl',
    category: 'Recipe',
    servings: 4,
    readyInMinutes: 40,
    healthScore: 82,
    diets: ['vegan', 'gluten free'],
    imageUrl: null,
    savedId: null,
    nutrients: [
      RecipeNutrient('Calories', 380, 'kcal'),
      RecipeNutrient('Protein', 14, 'g'),
      RecipeNutrient('Carbohydrates', 52, 'g'),
      RecipeNutrient('Fat', 12, 'g'),
      RecipeNutrient('Fiber', 11.2, 'g'),
    ],
  ),
  description: 'A hearty bowl of quinoa with vegetables and chickpeas.',
  ingredients: const [
    RecipeIngredient(name: 'Quinoa', amount: 200, unit: 'g'),
    RecipeIngredient(name: 'Salt and pepper', unit: 'to taste'),
  ],
  steps: const ['Simmer the vegetables.'],
  caloricBreakdown: const [
    (label: 'Carbs', percent: 56),
    (label: 'Protein', percent: 15),
    (label: 'Fat', percent: 29),
  ],
  sourceUrl: Uri.parse('https://example.com/recipe'),
);
