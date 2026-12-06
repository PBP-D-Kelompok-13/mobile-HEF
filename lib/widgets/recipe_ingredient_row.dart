import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/widgets/recipe_editor_panel.dart';
import 'package:material_ui/material_ui.dart';

const recipeCreateAssets = 'assets/images/recipe_create';

class RecipeIngredientFields {
  RecipeIngredientFields({String name = '', String weight = ''})
    : name = TextEditingController(text: name),
      weight = TextEditingController(text: weight);

  final TextEditingController name;
  final TextEditingController weight;
  final FocusNode focus = FocusNode();

  void dispose() {
    name.dispose();
    weight.dispose();
    focus.dispose();
  }
}

class RecipeIngredientRow extends StatelessWidget {
  const RecipeIngredientRow({
    super.key,
    required this.fields,
    required this.onChange,
    required this.onRemove,
    this.suggestions,
  });

  final RecipeIngredientFields fields;
  final VoidCallback onChange;
  final VoidCallback? onRemove;
  final Future<Iterable<String>> Function(String)? suggestions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 12,
          child: Autocomplete<String>(
            textEditingController: fields.name,
            focusNode: fields.focus,
            optionsBuilder: (editing) async {
              final query = editing.text.trim();
              final lookup = suggestions;
              if (lookup == null || query.length < 2) return const [];
              await Future<void>.delayed(const Duration(milliseconds: 400));
              if (!context.mounted || fields.name.text.trim() != query) {
                return const [];
              }
              return lookup(query);
            },
            onSelected: (_) => onChange(),
            fieldViewBuilder: (context, controller, focus, onSubmit) =>
                TextField(
                  controller: controller,
                  focusNode: focus,
                  maxLength: 120,
                  onChanged: (_) => onChange(),
                  onSubmitted: (_) => onSubmit(),
                  decoration: recipeEditorField(context, 'Search ingredient…'),
                ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 5,
          child: TextField(
            controller: fields.weight,
            onChanged: (_) => onChange(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: recipeEditorField(context, 'e.g. 100').copyWith(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: onRemove,
          tooltip: 'Remove ingredient',
          style: IconButton.styleFrom(
            minimumSize: const Size.square(44),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: SvgPicture.asset(
            '$recipeCreateAssets/remove-ingredient.svg',
            colorFilter: colors.brightness == Brightness.dark
                ? ColorFilter.mode(colors.onSurfaceVariant, BlendMode.srcIn)
                : null,
          ),
        ),
      ],
    );
  }
}
