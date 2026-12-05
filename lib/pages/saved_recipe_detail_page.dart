import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/pages/recipe_edit_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/widgets/recipe_result_view.dart';
import 'package:hef_mobile/widgets/stored_recipe_photo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SavedRecipeDetailPage extends StatefulWidget {
  const SavedRecipeDetailPage({
    super.key,
    required this.token,
    required this.id,
    required this.onChanged,
    required this.onDeleted,
    this.initial,
  });

  final String token;
  final int id;
  final ValueChanged<SavedRecipeSummary> onChanged;
  final ValueChanged<SavedRecipeSummary> onDeleted;
  final RecipeResult<SavedRecipeSummary>? initial;

  @override
  State<SavedRecipeDetailPage> createState() => _SavedRecipeDetailPageState();
}

class _SavedRecipeDetailPageState extends State<SavedRecipeDetailPage> {
  late Future<RecipeResult<SavedRecipeSummary>> _recipe;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _recipe = initial == null ? _load() : Future.value(initial);
  }

  Future<RecipeResult<SavedRecipeSummary>> _load() => context
      .read<ApiClient>()
      .getSavedRecipe(token: widget.token, id: widget.id);

  Future<void> _edit(RecipeResult<SavedRecipeSummary> result) async {
    final updated = await Navigator.of(context)
        .push<RecipeResult<SavedRecipeSummary>>(
          MaterialPageRoute<RecipeResult<SavedRecipeSummary>>(
            builder: (_) => RecipeEditPage(
              token: widget.token,
              id: widget.id,
              initial: result,
            ),
          ),
        );
    if (!mounted || updated == null) return;
    setState(() {
      _recipe = Future.value(updated);
    });
    widget.onChanged(updated.recipe);
  }

  Future<void> _delete(SavedRecipeSummary recipe) async {
    if (_deleting) return;
    final own = recipe.source == SavedRecipeSource.own;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(own ? 'Delete recipe?' : 'Remove bookmark?'),
        content: Text(
          own
              ? 'Delete “${recipe.title}” from My recipes?'
              : 'Remove “${recipe.title}” from Saved?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(own ? 'Delete' : 'Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await context.read<ApiClient>().deleteSavedRecipe(
        token: widget.token,
        id: recipe.id,
      );
      if (!mounted) return;
      widget.onDeleted(recipe);
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.statusCode == 404) {
        widget.onDeleted(recipe);
        Navigator.of(context).pop();
        return;
      }
      if (error is ApiException && error.statusCode == 401) {
        final auth = context.read<AuthState>();
        if (auth.token == widget.token) auth.clearSession();
      }
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException && error.statusCode != 401
                ? error.userMessage
                : 'Could not remove the recipe. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeToken = context.select<AuthState, String?>(
      (auth) => auth.token,
    );
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: activeToken != widget.token
            ? const Center(
                child: Text('Sign in again to view your saved recipe.'),
              )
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
                          const Text('Could not open the saved recipe.'),
                          TextButton(
                            onPressed: () => setState(() => _recipe = _load()),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  final result = snapshot.requireData;
                  final own = result.recipe.source == SavedRecipeSource.own;
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        child: RecipeResultView(
                          result: result,
                          isSaved: !own,
                          bookmarkPending: _deleting,
                          onBookmark: own
                              ? () => _edit(result)
                              : () => _delete(result.recipe),
                          onDelete: own ? () => _delete(result.recipe) : null,
                          onBack: Navigator.of(context).maybePop,
                          eyebrow: own ? 'My recipe' : 'From Spoonacular',
                          backLabel: 'Back to recipes',
                          actionLabel: own ? 'Edit recipe' : 'Remove bookmark',
                          draft: result.recipe.isDraft,
                          photo: own && result.recipe.imageUrl != null
                              ? StoredRecipePhoto(
                                  key: ObjectKey(result),
                                  id: widget.id,
                                  token: widget.token,
                                  height: 250,
                                )
                              : null,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
