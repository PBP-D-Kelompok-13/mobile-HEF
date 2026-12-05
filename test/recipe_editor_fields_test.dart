import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/widgets/recipe_ingredient_row.dart';
import 'package:hef_mobile/widgets/recipe_instruction_fields.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Ingredient and instruction controls keep their values and invoke actions',
    (tester) async {
      final ingredient = RecipeIngredientFields();
      final step = TextEditingController(text: 'Simmer.');
      addTearDown(ingredient.dispose);
      addTearDown(step.dispose);
      var removedIngredient = false;
      var addedStep = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                RecipeIngredientRow(
                  fields: ingredient,
                  onChange: () {},
                  onRemove: () => removedIngredient = true,
                ),
                RecipeInstructionFields(
                  steps: [step],
                  onAdd: () => addedStep = true,
                  onRemove: null,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).first, 'Carrot');
      await tester.enterText(find.byType(TextField).at(1), '100');
      await tester.tap(find.byTooltip('Remove ingredient'));
      await tester.tap(find.text('+ Add step'));
      expect(ingredient.name.text, 'Carrot');
      expect(ingredient.weight.text, '100');
      expect(step.text, 'Simmer.');
      expect(removedIngredient, isTrue);
      expect(addedStep, isTrue);
    },
  );
}
