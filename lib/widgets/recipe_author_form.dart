import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/widgets/recipe_editor_panel.dart';
import 'package:hef_mobile/widgets/recipe_ingredient_row.dart';
import 'package:hef_mobile/widgets/recipe_instruction_fields.dart';
import 'package:material_ui/material_ui.dart';

class RecipeAuthorForm extends StatefulWidget {
  const RecipeAuthorForm({
    super.key,
    this.initial,
    this.photo,
    this.onClearPhoto,
    this.preparingPhoto = false,
    this.suggestions,
    required this.onSubmit,
  });

  final RecipeResult<SavedRecipeSummary>? initial;
  final Widget? photo;
  final VoidCallback? onClearPhoto;
  final bool preparingPhoto;
  final Future<Iterable<String>> Function(String)? suggestions;
  final Future<void> Function(RecipeAuthorInput input, bool analyze) onSubmit;

  @override
  State<RecipeAuthorForm> createState() => _RecipeAuthorFormState();
}

class _RecipeAuthorFormState extends State<RecipeAuthorForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _servings;
  late final TextEditingController _description;
  late List<RecipeIngredientFields> _ingredients;
  late List<TextEditingController> _steps;
  bool _ingredientsChanged = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _title = TextEditingController(text: initial?.recipe.title ?? '');
    _servings = TextEditingController(text: '${initial?.recipe.servings ?? 1}');
    _description = TextEditingController(text: initial?.description ?? '');
    _ingredients = [
      for (final ingredient
          in initial?.ingredients ?? const <RecipeIngredient>[])
        RecipeIngredientFields(
          name: ingredient.name,
          weight: ingredient.amount?.toString() ?? '',
        ),
    ];
    if (_ingredients.isEmpty) _ingredients.addAll(_blankIngredients());
    _steps = [
      for (final step in initial?.steps ?? const <String>[])
        TextEditingController(text: step),
    ];
    if (_steps.isEmpty) _steps.add(TextEditingController());
  }

  List<RecipeIngredientFields> _blankIngredients() =>
      List.generate(3, (_) => RecipeIngredientFields());

  @override
  void dispose() {
    _title.dispose();
    _servings.dispose();
    _description.dispose();
    for (final field in _ingredients) {
      field.dispose();
    }
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _clear() {
    final oldIngredients = _ingredients;
    final oldSteps = _steps;
    _form.currentState?.reset();
    _title.clear();
    _servings.text = '1';
    _description.clear();
    widget.onClearPhoto?.call();
    setState(() {
      _ingredients = _blankIngredients();
      _steps = [TextEditingController()];
      _ingredientsChanged = true;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final ingredient in oldIngredients) {
        ingredient.dispose();
      }
      for (final step in oldSteps) {
        step.dispose();
      }
    });
  }

  void _removeIngredient(RecipeIngredientFields fields) {
    setState(() {
      _ingredients.remove(fields);
      _ingredientsChanged = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => fields.dispose());
  }

  void _removeStep() {
    final step = _steps.last;
    setState(_steps.removeLast);
    WidgetsBinding.instance.addPostFrameCallback((_) => step.dispose());
  }

  Future<void> _submit({required bool analyze}) async {
    if (_submitting ||
        widget.preparingPhoto ||
        !(_form.currentState?.validate() ?? false)) {
      return;
    }
    final includeIngredients = widget.initial == null || _ingredientsChanged;
    final items = <RecipeIngredientInput>[];
    if (includeIngredients) {
      for (final row in _ingredients) {
        final name = row.name.text.trim();
        final weight = row.weight.text.trim();
        if (name.isEmpty && weight.isEmpty) continue;
        if (name.isEmpty || !RecipeIngredientInput.isValidWeight(weight)) {
          setState(
            () => _error = 'Enter a name and a weight from 0.01 to 10,000 g for each ingredient.',
          );
          return;
        }
        items.add(RecipeIngredientInput(name, weight.replaceAll(',', '.')));
      }
      if (items.isEmpty) {
        setState(() => _error = 'Add at least one ingredient.');
        return;
      }
    }
    final instructions = _steps
        .map((step) => step.text.trim())
        .where((step) => step.isNotEmpty)
        .join('\n');
    if (instructions.length > 10000) {
      setState(
        () => _error = 'Instructions must be 10,000 characters or fewer.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        RecipeAuthorInput(
          title: _title.text.trim(),
          servings: int.parse(_servings.text.trim()),
          description: _description.text.trim(),
          ingredients: includeIngredients ? items : null,
          instructions: instructions,
        ),
        analyze,
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RecipeEditorPanel(
            title: 'Recipe details',
            children: [
              _label(
                'Recipe title',
                TextFormField(
                  controller: _title,
                  maxLength: 120,
                  decoration: recipeEditorField(
                    context,
                    'e.g. Roasted Vegetable Quinoa Bowl',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a recipe title.'
                      : null,
                ),
              ),
              _label(
                'Servings',
                TextFormField(
                  controller: _servings,
                  keyboardType: TextInputType.number,
                  decoration: recipeEditorField(context, '4'),
                  validator: (value) {
                    final number = int.tryParse(value?.trim() ?? '');
                    return number == null || number < 1 || number > 50
                        ? 'Enter 1 to 50 servings.'
                        : null;
                  },
                ),
              ),
              if (widget.photo case final photo?) _label('Recipe photo', photo),
              _label(
                'Description',
                TextField(
                  controller: _description,
                  maxLength: 4000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: recipeEditorField(
                    context,
                    'A short description of your recipe',
                    multiline: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const RecipeEditorPanel(
            title: 'How it works',
            highlight: true,
            children: [
              Text(
                'Add ingredients and amounts. Spoonacular estimates nutrition per serving from these details.',
              ),
              Text(
                'Analysis can return a Health Score (0–100) and dietary labels when available.',
              ),
              Text('Your analyzed recipe is saved under My recipes.'),
            ],
          ),
          const SizedBox(height: 24),
          RecipeEditorPanel(
            title: 'Ingredients',
            hint: 'Use raw weight in grams',
            children: [
              Row(
                children: [
                  const Expanded(flex: 12, child: Text('Ingredient')),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: Text(
                      'Amount (g)',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(width: 52),
                ],
              ),
              for (final ingredient in _ingredients)
                RecipeIngredientRow(
                  key: ObjectKey(ingredient),
                  fields: ingredient,
                  suggestions: widget.suggestions,
                  onChange: () => _ingredientsChanged = true,
                  onRemove: _ingredients.length == 1
                      ? null
                      : () => _removeIngredient(ingredient),
                ),
              FilledButton.tonal(
                onPressed: _ingredients.length >= 30
                    ? null
                    : () {
                        setState(() {
                          _ingredients.add(RecipeIngredientFields());
                          _ingredientsChanged = true;
                        });
                      },
                child: const Text('+ Add ingredient'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          RecipeInstructionFields(
            steps: _steps,
            onAdd: _steps.length >= 100
                ? null
                : () => setState(() => _steps.add(TextEditingController())),
            onRemove: _steps.length <= 1 ? null : _removeStep,
          ),
          const SizedBox(height: 24),
          if (_error case final message?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(message, style: TextStyle(color: colors.error)),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.outline),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: (_submitting || widget.preparingPhoto)
                        ? null
                        : () => _submit(analyze: true),
                    child: Text(_submitting ? 'Saving…' : 'Analyze recipe'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: (_submitting || widget.preparingPhoto)
                        ? null
                        : () => _submit(analyze: false),
                    child: const Text('Save as draft'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: (_submitting || widget.preparingPhoto)
                        ? null
                        : _clear,
                    child: const Text('Clear form'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [Text(label), const SizedBox(height: 6), field],
  );
}
