import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/pages/recipe_author_pane.dart';
import 'package:hef_mobile/pages/recipe_edit_page.dart';
import 'package:hef_mobile/pages/recipe_result_page.dart';
import 'package:hef_mobile/pages/saved_recipe_detail_page.dart';
import 'package:hef_mobile/pages/saved_recipes_pane.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_guard.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/recipe_bookmarks.dart';
import 'package:hef_mobile/widgets/recipe_discovery_card.dart';
import 'package:hef_mobile/widgets/recipe_tabs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RecipeDiscoverPage extends StatelessWidget {
  const RecipeDiscoverPage({super.key}) : initialTab = RecipeTab.discover;
  const RecipeDiscoverPage.saved({super.key}) : initialTab = RecipeTab.saved;

  final RecipeTab initialTab;

  @override
  Widget build(BuildContext context) {
    final token = context.select<AuthState, String?>((auth) => auth.token);
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: navigator.canPop()
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: navigator.maybePop,
                icon: SvgPicture.asset(
                  '$recipeDiscoverAssets/back.svg',
                  colorFilter: ColorFilter.mode(
                    Theme.of(context).colorScheme.onSurface,
                    BlendMode.srcIn,
                  ),
                ),
              )
            : null,
      ),
      body: SafeArea(
        child: token == null
            ? Center(
                child: FilledButton(
                  onPressed: () => ensureLoggedIn(context),
                  child: const Text('Sign in to explore recipes'),
                ),
              )
            : _RecipeModuleBody(
                key: ValueKey(token),
                token: token,
                initialTab: initialTab,
              ),
      ),
    );
  }
}

class _RecipeModuleBody extends StatefulWidget {
  const _RecipeModuleBody({
    super.key,
    required this.token,
    required this.initialTab,
  });

  final String token;
  final RecipeTab initialTab;

  @override
  State<_RecipeModuleBody> createState() => _RecipeModuleBodyState();
}

class _RecipeModuleBodyState extends State<_RecipeModuleBody> {
  late RecipeTab _tab = widget.initialTab;
  late final _visited = {widget.initialTab};
  late final RecipeBookmarks _bookmarks;
  int _savedRevision = 0;

  @override
  void initState() {
    super.initState();
    _bookmarks = RecipeBookmarks(context.read<ApiClient>(), widget.token);
  }

  @override
  void dispose() {
    _bookmarks.dispose();
    super.dispose();
  }

  void _select(RecipeTab tab) {
    setState(() {
      _tab = tab;
      _visited.add(tab);
      if (tab == RecipeTab.saved) _savedRevision++;
    });
  }

  void _refreshSaved() {
    if (mounted) setState(() => _savedRevision++);
  }

  void _onCreated(RecipeResult<SavedRecipeSummary> recipe) {
    _select(RecipeTab.saved);
    _viewSaved(recipe.recipe, initial: recipe);
  }

  Future<void> _viewSaved(
    SavedRecipeSummary recipe, {
    RecipeResult<SavedRecipeSummary>? initial,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.recipeSavedDetail),
        builder: (_) => SavedRecipeDetailPage(
          token: widget.token,
          id: recipe.id,
          initial: initial,
          onChanged: (_) => _refreshSaved(),
          onDeleted: (recipe) {
            if (!mounted) return;
            if (recipe.spoonacularId case final id?) _bookmarks.markRemoved(id);
            _refreshSaved();
          },
        ),
      ),
    );
  }

  Future<void> _editSaved(SavedRecipeSummary recipe) async {
    final result = await Navigator.of(context)
        .push<RecipeResult<SavedRecipeSummary>>(
          MaterialPageRoute<RecipeResult<SavedRecipeSummary>>(
            settings: const RouteSettings(name: AppRoutes.recipeEdit),
            builder: (_) => RecipeEditPage(token: widget.token, id: recipe.id),
          ),
        );
    if (!mounted || result == null) return;
    _refreshSaved();
    if (!result.recipe.isDraft) {
      await _viewSaved(result.recipe, initial: result);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Recipe updated.')));
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: _tab.index,
      children: [
        if (_visited.contains(RecipeTab.discover))
          _DiscoverContent(
            token: widget.token,
            bookmarks: _bookmarks,
            onTab: _select,
          )
        else
          const SizedBox.shrink(),
        if (_visited.contains(RecipeTab.create))
          RecipeAuthorPane(
            token: widget.token,
            onSaved: _onCreated,
            onTab: _select,
          )
        else
          const SizedBox.shrink(),
        if (_visited.contains(RecipeTab.saved))
          SavedRecipesPane(
            token: widget.token,
            revision: _savedRevision,
            onTab: _select,
            onView: _viewSaved,
            onEdit: _editSaved,
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}

enum _Diet {
  all('All', null),
  vegetarian('Vegetarian', 'vegetarian'),
  vegan('Vegan', 'vegan'),
  glutenFree('Gluten free', 'gluten free');

  const _Diet(this.label, this.value);
  final String label;
  final String? value;
}

enum _Sort {
  popularity('Popularity', 'popularity'),
  healthiness('Health score', 'healthiness'),
  time('Cooking time', 'time');

  const _Sort(this.label, this.value);
  final String label;
  final String value;
}

class _DiscoverContent extends StatefulWidget {
  const _DiscoverContent({
    required this.token,
    required this.bookmarks,
    required this.onTab,
  });

  final String token;
  final RecipeBookmarks bookmarks;
  final ValueChanged<RecipeTab> onTab;

  @override
  State<_DiscoverContent> createState() => _DiscoverContentState();
}

class _DiscoverContentState extends State<_DiscoverContent> {
  final _search = TextEditingController();
  RecipeBookmarks get _bookmarks => widget.bookmarks;
  Timer? _debounce;
  int _requestVersion = 0;
  _Diet _diet = _Diet.all;
  _Sort _sort = _Sort.popularity;
  bool _quick = false;
  bool _loading = true;
  String? _error;
  RecipeSearchResult? _result;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch(_requestVersion));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _searchFromStart({bool debounce = false}) async {
    _debounce?.cancel();
    final version = ++_requestVersion;
    setState(() {
      _loading = true;
      _result = null;
      _error = null;
    });
    if (debounce) {
      _debounce = Timer(
        const Duration(milliseconds: 450),
        () => unawaited(_fetch(version)),
      );
      return;
    }
    await _fetch(version);
  }

  Future<void> _loadMore() async {
    final current = _result;
    final offset = current?.nextOffset;
    if (_loading || current == null || offset == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch(_requestVersion, previous: current, offset: offset);
  }

  Future<void> _fetch(
    int version, {
    RecipeSearchResult? previous,
    int offset = 0,
  }) async {
    final bookmarkRevision = _bookmarks.revision;
    try {
      final result = await context.read<ApiClient>().discoverRecipes(
        token: widget.token,
        query: _search.text.trim(),
        diet: _diet.value,
        maxReadyTime: _quick ? 29 : null,
        sort: _sort.value,
        offset: offset,
      );
      if (!mounted || version != _requestVersion) return;
      _bookmarks.synchronize(result.recipes, bookmarkRevision);
      setState(() {
        if (previous == null) {
          _result = result;
        } else {
          final recipes = {
            for (final recipe in previous.recipes) recipe.spoonacularId: recipe,
            for (final recipe in result.recipes) recipe.spoonacularId: recipe,
          };
          _result = RecipeSearchResult(
            count: result.count,
            nextOffset: result.nextOffset,
            recipes: recipes.values.toList(growable: false),
          );
        }
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted || version != _requestVersion) return;
      if (error.statusCode == 401) {
        final auth = context.read<AuthState>();
        if (auth.token == widget.token) auth.clearSession();
        return;
      }
      _showError(
        error.statusCode == 502
            ? 'Spoonacular is unavailable right now. Please try again shortly.'
            : error.userMessage,
      );
    } catch (_) {
      if (!mounted || version != _requestVersion) return;
      _showError(
        'Could not load recipes. Check your connection and try again.',
      );
    }
  }

  Future<void> _openResult(DiscoveredRecipe recipe) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.recipeResult),
        builder: (_) => RecipeResultPage(
          spoonacularId: recipe.spoonacularId,
          token: widget.token,
          bookmarks: _bookmarks,
        ),
      ),
    );
  }

  Future<void> _toggleBookmark(DiscoveredRecipe recipe) async {
    try {
      await _bookmarks.toggle(recipe);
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

  void _showError(String message) {
    setState(() {
      _error = message;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final result = _result;
    final error = _error;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: RefreshIndicator(
          onRefresh: _searchFromStart,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recipe Analyzer',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Discover recipes from Spoonacular, or create your own and analyze its nutrition.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      RecipeTabs(
                        current: RecipeTab.discover,
                        onSelect: widget.onTab,
                      ),
                      const SizedBox(height: 24),
                      _searchField(context),
                      const SizedBox(height: 16),
                      _filters(context),
                      const SizedBox(height: 24),
                      _browseControls(context, result?.count),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              if (result != null)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: result.recipes.length,
                    itemBuilder: (_, index) {
                      final recipe = result.recipes[index];
                      return ListenableBuilder(
                        key: ValueKey(recipe.spoonacularId),
                        listenable: _bookmarks,
                        builder: (_, _) => RecipeDiscoveryCard(
                          recipe: recipe,
                          saved: _bookmarks.savedIdFor(recipe) != null,
                          bookmarkPending: _bookmarks.isPending(
                            recipe.spoonacularId,
                          ),
                          onView: () => _openResult(recipe),
                          onBookmark: () => _toggleBookmark(recipe),
                        ),
                      );
                    },
                    separatorBuilder: (_, _) => const SizedBox(height: 24),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Loading recipes',
                          ),
                        ),
                      if (error != null) ...[
                        Text(error, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: result == null
                              ? _searchFromStart
                              : _loadMore,
                          child: const Text('Try again'),
                        ),
                      ],
                      if (result != null && result.recipes.isEmpty)
                        const Text(
                          'No recipes found. Try a different search or filter.',
                        ),
                      if (result != null && result.recipes.isNotEmpty) ...[
                        Text(
                          'Showing ${result.recipes.length} of ${result.count} recipes',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (!_loading &&
                            error == null &&
                            result.nextOffset != null) ...[
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: _loadMore,
                            child: const Text('Load more recipes'),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: _search,
      onChanged: (_) => _searchFromStart(debounce: true),
      onSubmitted: (_) => _searchFromStart(),
      textInputAction: TextInputAction.search,
      maxLength: 120,
      decoration: InputDecoration(
        hintText: 'Search recipes, e.g. pasta, tofu, salad',
        counterText: '',
        hintStyle: TextStyle(
          fontFamily: 'SourceSans3',
          fontSize: 13,
          color: colors.onSurfaceVariant,
        ),
        prefixIcon: const Icon(Icons.search, size: 19),
        prefixIconColor: colors.primary,
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: colors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: colors.outline),
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 16,
        ),
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    FilterChip chip(
      String label,
      bool selected,
      ValueChanged<bool> onSelected,
    ) {
      return FilterChip(
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? colors.onPrimary : colors.onSurface,
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: colors.primary,
        shape: const StadiumBorder(),
        side: BorderSide(color: selected ? colors.primary : colors.outline),
        onSelected: onSelected,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final diet in _Diet.values)
          chip(diet.label, _diet == diet && (diet != _Diet.all || !_quick), (
            active,
          ) {
            if (diet == _Diet.all) _quick = false;
            _diet = active ? diet : _Diet.all;
            _searchFromStart();
          }),
        chip('Under 30 min', _quick, (active) {
          _quick = active;
          _searchFromStart();
        }),
      ],
    );
  }

  Widget _browseControls(BuildContext context, int? count) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Search results',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (count != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'recipe' : 'recipes'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_Sort>(
                value: _sort,
                isExpanded: true,
                icon: SvgPicture.asset(
                  '$recipeDiscoverAssets/chevron.svg',
                  colorFilter: ColorFilter.mode(
                    colors.primary,
                    BlendMode.srcIn,
                  ),
                ),
                items: [
                  for (final sort in _Sort.values)
                    DropdownMenuItem(
                      value: sort,
                      child: Text('Sort by: ${sort.label}'),
                    ),
                ],
                onChanged: (sort) {
                  if (sort == null || _sort == sort) return;
                  _sort = sort;
                  _searchFromStart();
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: SvgPicture.asset(
                '$recipeDiscoverAssets/information.svg',
                colorFilter: ColorFilter.mode(
                  colors.onSurfaceVariant,
                  BlendMode.srcIn,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Recipes, photos and nutrition values are provided by Spoonacular. Nutrition is an estimate per serving.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
