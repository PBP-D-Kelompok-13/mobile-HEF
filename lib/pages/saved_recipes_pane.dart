import 'dart:async';

import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/widgets/recipe_editor_panel.dart';
import 'package:hef_mobile/widgets/recipe_tabs.dart';
import 'package:hef_mobile/widgets/saved_recipe_section.dart';
import 'package:material_ui/material_ui.dart';

class SavedRecipesPane extends StatefulWidget {
  const SavedRecipesPane({
    super.key,
    required this.token,
    required this.revision,
    required this.onTab,
    required this.onView,
    this.onEdit,
  });

  final String token;
  final int revision;
  final ValueChanged<RecipeTab> onTab;
  final ValueChanged<SavedRecipeSummary> onView;
  final ValueChanged<SavedRecipeSummary>? onEdit;

  @override
  State<SavedRecipesPane> createState() => _SavedRecipesPaneState();
}

enum _SavedSort {
  newest('Newest first'),
  oldest('Oldest first'),
  title('Title A–Z');

  const _SavedSort(this.label);
  final String label;
}

class _SavedRecipesPaneState extends State<SavedRecipesPane> {
  _SavedSort _sort = _SavedSort.newest;
  final _search = TextEditingController();
  String _query = '';
  Timer? _debounce;
  int _refreshRevision = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _updateQuery(String value) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  Widget _toolbar(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final search = TextField(
      controller: _search,
      maxLength: 120,
      textInputAction: TextInputAction.search,
      onChanged: _updateQuery,
      onSubmitted: (value) {
        _debounce?.cancel();
        setState(() => _query = value.trim());
      },
      decoration: recipeEditorField(context, 'Search saved recipes').copyWith(
        prefixIcon: const Icon(Icons.search, size: 18),
        prefixIconColor: colors.primary,
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _search.clear();
                  _debounce?.cancel();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: colors.surface,
      ),
    );
    final sort = PopupMenuButton<_SavedSort>(
      tooltip: 'Sort saved recipes',
      initialValue: _sort,
      onSelected: (value) => setState(() => _sort = value),
      itemBuilder: (_) => [
        for (final value in _SavedSort.values)
          PopupMenuItem(value: value, child: Text(value.label)),
      ],
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.outline),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_sort.label, style: theme.textTheme.labelMedium),
              const SizedBox(width: 5),
              const Icon(Icons.keyboard_arrow_down, size: 17),
            ],
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 330) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 8),
              Align(alignment: AlignmentDirectional.centerEnd, child: sort),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: search),
            const SizedBox(width: 8),
            sort,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: RefreshIndicator(
          onRefresh: () async => setState(() => _refreshRevision++),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
            children: [
              Text(
                'Recipe Analyzer',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Find your Spoonacular bookmarks, drafts, and analyzed recipes.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              RecipeTabs(current: RecipeTab.saved, onSelect: widget.onTab),
              const SizedBox(height: 24),
              _toolbar(context),
              const SizedBox(height: 24),
              for (final source in [
                SavedRecipeSource.spoonacular,
                SavedRecipeSource.own,
              ]) ...[
                SavedRecipeSection(
                  key: ValueKey(source),
                  token: widget.token,
                  source: source,
                  query: _query,
                  sort: _sort.name,
                  revision: widget.revision + _refreshRevision,
                  onView: widget.onView,
                  onEdit: widget.onEdit,
                  onHeaderAction: () => widget.onTab(
                    source == SavedRecipeSource.own
                        ? RecipeTab.create
                        : RecipeTab.discover,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
