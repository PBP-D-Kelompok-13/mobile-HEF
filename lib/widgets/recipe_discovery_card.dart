import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/widgets/recipe_photo.dart';
import 'package:material_ui/material_ui.dart';

const recipeDiscoverAssets = 'assets/images/recipe_discovery';

class RecipeDiscoveryCard extends StatelessWidget {
  const RecipeDiscoveryCard({
    super.key,
    required this.recipe,
    required this.saved,
    required this.bookmarkPending,
    required this.onView,
    required this.onBookmark,
  });

  final DiscoveredRecipe recipe;
  final bool saved;
  final bool bookmarkPending;
  final VoidCallback onView;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final score = recipe.healthScore;
    final metadata = [
      if (recipe.readyInMinutes case final minutes?) '$minutes min',
      '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
    ].join(' · ');
    final calories = recipe.nutrient('Calories');
    final macros = [
      for (final (name, label) in [
        ('Protein', 'Protein'),
        ('Carbohydrates', 'Carbs'),
        ('Fat', 'Fat'),
      ])
        if (recipe.nutrient(name) case final nutrient?)
          '$label ${_quantity(nutrient)}',
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RecipeCover(
              recipe: recipe,
              saved: saved,
              bookmarkPending: bookmarkPending,
              onBookmark: onBookmark,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(metadata, style: _muted(context)),
                  const SizedBox(height: 5),
                  Text(
                    recipe.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [
                      if (score != null) 'Health score ${_number(score)}',
                      'Spoonacular',
                    ].join(' · '),
                    style: _muted(context),
                  ),
                  if (macros.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final macro in macros)
                          _RecipePill(
                            label: macro,
                            background: theme.scaffoldBackgroundColor,
                            color: colors.onSurface,
                            border: colors.outline,
                          ),
                      ],
                    ),
                  ],
                  if (calories != null || recipe.diets.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    if (calories != null)
                      Row(
                        children: [
                          SvgPicture.asset(
                            '$recipeDiscoverAssets/flame.svg',
                            colorFilter: ColorFilter.mode(
                              colors.primary,
                              BlendMode.srcIn,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${_quantity(calories)} per serving',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (recipe.diets.isNotEmpty)
                      Text(
                        recipe.diets.map(_capitalize).join(' · '),
                        style: _muted(context),
                      ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onView,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(45),
                        textStyle: const TextStyle(
                          fontFamily: 'SourceSans3',
                          fontWeight: FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                      child: const Text('View recipe'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeCover extends StatelessWidget {
  const _RecipeCover({
    required this.recipe,
    required this.saved,
    required this.bookmarkPending,
    required this.onBookmark,
  });

  final DiscoveredRecipe recipe;
  final bool saved;
  final bool bookmarkPending;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        RecipePhoto(imageUrl: recipe.imageUrl, height: 212, radius: 16),
        PositionedDirectional(
          start: 14,
          top: 14,
          child: _RecipePill(
            label: recipe.category,
            background: colors.surface,
            color: colors.primary,
          ),
        ),
        PositionedDirectional(
          end: 6,
          top: 6,
          child: IconButton(
            tooltip: saved ? 'Remove bookmark' : 'Save recipe',
            onPressed: bookmarkPending ? null : onBookmark,
            icon: bookmarkPending
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Updating bookmark',
                    ),
                  )
                : SvgPicture.asset(
                    '$recipeDiscoverAssets/${saved ? 'bookmarked' : 'bookmark'}.svg',
                  ),
          ),
        ),
      ],
    );
  }
}

class _RecipePill extends StatelessWidget {
  const _RecipePill({
    required this.label,
    required this.background,
    required this.color,
    this.border,
  });

  final String label;
  final Color background;
  final Color color;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: border == null ? null : Border.all(color: border!),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ),
    );
  }
}

TextStyle? _muted(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.labelSmall?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
}

String _capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

String _quantity(RecipeNutrient nutrient) =>
    '${_number(nutrient.amount)} ${nutrient.unit}'.trimRight();

String _number(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
