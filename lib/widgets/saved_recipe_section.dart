import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/widgets/saved_recipe_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class SavedRecipeSection extends StatefulWidget {
  const SavedRecipeSection({
    super.key,
    required this.token,
    required this.source,
    required this.query,
    required this.sort,
    required this.revision,
    required this.onView,
    required this.onHeaderAction,
    this.onEdit,
  });

  final String token;
  final SavedRecipeSource source;
  final String query;
  final String sort;
  final int revision;
  final ValueChanged<SavedRecipeSummary> onView;
  final ValueChanged<SavedRecipeSummary>? onEdit;
  final VoidCallback onHeaderAction;

  @override
  State<SavedRecipeSection> createState() => _SavedRecipeSectionState();
}

class _SavedRecipeSectionState extends State<SavedRecipeSection> {
  SavedRecipeResults? _results;
  String? _error;
  bool _loading = true;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant SavedRecipeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query ||
        widget.sort != oldWidget.sort ||
        widget.revision != oldWidget.revision) {
      _start();
    }
  }

  void _start() {
    _results = null;
    _error = null;
    _loading = true;
    _fetch(offset: 0, generation: ++_generation);
  }

  Future<void> _fetch({required int offset, required int generation}) async {
    try {
      final result = await context.read<ApiClient>().listSavedRecipes(
        token: widget.token,
        source: widget.source,
        query: widget.query,
        sort: widget.sort,
        offset: offset,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        final merged = {
          for (final recipe
              in _results?.recipes ?? const <SavedRecipeSummary>[])
            recipe.id: recipe,
          for (final recipe in result.recipes) recipe.id: recipe,
        };
        _results = SavedRecipeResults(
          merged.values.toList(),
          result.count,
          result.nextOffset,
        );
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      if (error is ApiException && error.statusCode == 401) {
        final auth = context.read<AuthState>();
        if (auth.token == widget.token) auth.clearSession();
      }
      setState(() {
        _error = error is ApiException
            ? error.userMessage
            : 'Could not load saved recipes.';
        _loading = false;
      });
    }
  }

  void _loadMore() {
    final next = _results?.nextOffset;
    if (_loading || next == null) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    _fetch(offset: next, generation: _generation);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final own = widget.source == SavedRecipeSource.own;
    final result = _results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              own ? 'My recipes' : 'From Spoonacular',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (result != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 12,
                  ),
                  child: Text(
                    '${result.count} ${own ? 'created' : 'saved'}',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ),
          ],
        ),
        if (widget.query.isEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: widget.onHeaderAction,
              icon: Icon(own ? Icons.add : Icons.arrow_forward, size: 18),
              label: Text(own ? 'Create new recipe' : 'Find more recipes'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                textStyle: theme.textTheme.labelMedium,
              ),
            ),
          ),
        if (result != null)
          for (final recipe in result.recipes)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SavedRecipeCard(
                recipe: recipe,
                onView: () => widget.onView(recipe),
                onEdit: own && widget.onEdit != null
                    ? () => widget.onEdit!(recipe)
                    : null,
              ),
            ),
        if (result != null && result.recipes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              widget.query.isNotEmpty
                  ? 'No recipes match this search.'
                  : (own
                        ? 'You haven’t created a recipe yet.'
                        : 'No Spoonacular recipes saved yet.'),
            ),
          ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_error case final error?) ...[
          Text(error),
          TextButton(
            onPressed: result == null ? () => setState(_start) : _loadMore,
            child: const Text('Try again'),
          ),
        ],
        if (result != null &&
            result.nextOffset != null &&
            !_loading &&
            _error == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _loadMore,
                child: const Text('Load more'),
              ),
            ),
          ),
      ],
    );
  }
}
