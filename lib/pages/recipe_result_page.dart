import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/recipe_bookmarks.dart';
import 'package:hef_mobile/widgets/recipe_result_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RecipeResultPage extends StatefulWidget {
  const RecipeResultPage({
    super.key,
    required this.spoonacularId,
    required this.token,
    required this.bookmarks,
  });

  final int spoonacularId;
  final String token;
  final RecipeBookmarks bookmarks;

  @override
  State<RecipeResultPage> createState() => _RecipeResultPageState();
}

class _RecipeResultPageState extends State<RecipeResultPage> {
  late Future<RecipeResult<DiscoveredRecipe>> _result;

  @override
  void initState() {
    super.initState();
    _result = _loadResult();
  }

  Future<RecipeResult<DiscoveredRecipe>> _loadResult() async {
    final revision = widget.bookmarks.revision;
    try {
      final result = await context.read<ApiClient>().getSpoonacularRecipe(
        token: widget.token,
        spoonacularId: widget.spoonacularId,
      );
      if (mounted) widget.bookmarks.synchronize([result.recipe], revision);
      return result;
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 401) {
        final auth = context.read<AuthState>();
        if (auth.token == widget.token) auth.clearSession();
      }
      rethrow;
    }
  }

  Future<void> _toggleBookmark(RecipeResult<DiscoveredRecipe> result) async {
    try {
      await widget.bookmarks.toggle(result.recipe);
    } catch (error) {
      if (!mounted) return;
      final auth = context.read<AuthState>();
      if (error is ApiException &&
          error.statusCode == 401 &&
          auth.token == widget.token) {
        auth.clearSession();
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(recipeBookmarkError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeToken = context.select<AuthState, String?>(
      (auth) => auth.token,
    );
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: Navigator.of(context).maybePop,
          icon: SvgPicture.asset(
            '$recipeResultAssets/back.svg',
            colorFilter: ColorFilter.mode(colors.onSurface, BlendMode.srcIn),
          ),
        ),
      ),
      body: SafeArea(
        child: activeToken != widget.token
            ? const Center(child: Text('Sign in again to open this recipe.'))
            : FutureBuilder<RecipeResult<DiscoveredRecipe>>(
                future: _result,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading recipe',
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final message = switch (error) {
                      ApiException(statusCode: 401) =>
                        'Sign in again to open this recipe.',
                      ApiException(statusCode: 404) =>
                        'This recipe is no longer available.',
                      ApiException(statusCode: 502) =>
                        'Spoonacular is unavailable. Try again shortly.',
                      _ => 'Could not open this recipe. Check your connection and try again.',
                    };
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(message, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _result = _loadResult()),
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final result = snapshot.requireData;
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        child: ListenableBuilder(
                          listenable: widget.bookmarks,
                          builder: (context, _) => RecipeResultView(
                            result: result,
                            isSaved:
                                widget.bookmarks.savedIdFor(result.recipe) !=
                                null,
                            bookmarkPending: widget.bookmarks.isPending(
                              widget.spoonacularId,
                            ),
                            onBookmark: () => _toggleBookmark(result),
                            onBack: Navigator.of(context).maybePop,
                          ),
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
