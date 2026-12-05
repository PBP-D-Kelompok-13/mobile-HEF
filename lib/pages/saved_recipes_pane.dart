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
  String _query = '';
  Timer? _debounce;
  int _refreshRevision = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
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
                'Saved recipes. Spoonacular estimates nutrition and health score. Dietary labels appear when available.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              RecipeTabs(current: RecipeTab.saved, onSelect: widget.onTab),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      maxLength: 120,
                      onChanged: (value) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 350),
                          () {
                            if (mounted) setState(() => _query = value.trim());
                          },
                        );
                      },
                      decoration:
                          recipeEditorField(
                            context,
                            'Search saved recipes',
                          ).copyWith(
                            prefixIcon: const Icon(Icons.search, size: 18),
                            prefixIconColor: theme.colorScheme.primary,
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<_SavedSort>(
                      value: _sort,
                      items: [
                        for (final option in _SavedSort.values)
                          DropdownMenuItem(
                            value: option,
                            child: Text(option.label),
                          ),
                      ],
                      onChanged: (sort) {
                        if (sort != null) setState(() => _sort = sort);
                      },
                    ),
                  ),
                ],
              ),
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
