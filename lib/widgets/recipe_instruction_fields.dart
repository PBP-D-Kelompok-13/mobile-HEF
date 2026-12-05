import 'package:hef_mobile/widgets/recipe_editor_panel.dart';
import 'package:material_ui/material_ui.dart';

class RecipeInstructionFields extends StatelessWidget {
  const RecipeInstructionFields({
    super.key,
    required this.steps,
    required this.onAdd,
    required this.onRemove,
  });

  final List<TextEditingController> steps;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return RecipeEditorPanel(
      title: 'Instructions',
      hint: 'Optional · your own notes',
      children: [
        for (final (index, step) in steps.indexed)
          TextField(
            key: ObjectKey(step),
            controller: step,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            decoration: recipeEditorField(
              context,
              index == 0
                  ? 'e.g. Roast the sweet potato at 220°C for 25 minutes…'
                  : 'Step ${index + 1}',
              multiline: true,
            ),
          ),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: onAdd,
                child: const Text('+ Add step'),
              ),
            ),
            TextButton(onPressed: onRemove, child: const Text('Remove step')),
          ],
        ),
        const Text(
          'Instructions are saved with your recipe. Nutrition and health results use the ingredients you list.',
        ),
      ],
    );
  }
}
