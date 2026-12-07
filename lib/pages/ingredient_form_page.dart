import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:hef_mobile/widgets/ingredient_form.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Add (when [ingredient] is null) or Edit Ingredient page.
/// Pops with `true` when the ingredient was saved.
class IngredientFormPage extends StatelessWidget {
  const IngredientFormPage({this.ingredient, super.key});

  final Ingredient? ingredient;

  bool get _isEditing => ingredient != null;

  Future<void> _submit(BuildContext context, IngredientInput input) async {
    final api = context.read<IngredientApi>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      if (_isEditing) {
        await api.update(ingredient!.id, input);
      } else {
        await api.create(input);
      }
      navigator.pop(true);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save the ingredient. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Ingredient' : 'Add Ingredient',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
              IngredientForm(
                initial: ingredient,
                submitLabel: _isEditing ? 'Edit' : 'Add',
                onSubmit: (input) => _submit(context, input),
                onCancel: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
