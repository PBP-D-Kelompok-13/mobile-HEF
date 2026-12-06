import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/pages/recipe_author_pane.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RecipeEditPage extends StatefulWidget {
  const RecipeEditPage({
    super.key,
    required this.token,
    required this.id,
    this.initial,
  });

  final String token;
  final int id;
  final RecipeResult<SavedRecipeSummary>? initial;

  @override
  State<RecipeEditPage> createState() => _RecipeEditPageState();
}

class _RecipeEditPageState extends State<RecipeEditPage> {
  late Future<RecipeResult<SavedRecipeSummary>> _recipe;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _recipe = initial == null ? _load() : Future.value(initial);
  }

  Future<RecipeResult<SavedRecipeSummary>> _load() => context
      .read<ApiClient>()
      .getSavedRecipe(token: widget.token, id: widget.id);

  @override
  Widget build(BuildContext context) {
    final token = context.select<AuthState, String?>((auth) => auth.token);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: token != widget.token
            ? const Center(child: Text('Sign in again to edit your recipe.'))
            : FutureBuilder<RecipeResult<SavedRecipeSummary>>(
                future: _recipe,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Could not open the recipe for editing.'),
                          TextButton(
                            onPressed: () => setState(() => _recipe = _load()),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  final result = snapshot.requireData;
                  if (result.recipe.source != SavedRecipeSource.own) {
                    return const Center(
                      child: Text('You can edit recipes you created.'),
                    );
                  }
                  return RecipeAuthorPane(
                    token: widget.token,
                    initial: result,
                    onSaved: Navigator.of(context).pop,
                  );
                },
              ),
      ),
    );
  }
}
