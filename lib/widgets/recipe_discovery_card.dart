import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:material_ui/material_ui.dart';

const recipeDiscoverAssets = 'assets/images/recipe_discovery';

class RecipeDiscoveryCard extends StatelessWidget {
  const RecipeDiscoveryCard({super.key, required this.recipe});

  final DiscoveredRecipe recipe;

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
            _RecipeCover(recipe: recipe),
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
                      onPressed: () => _showPreview(context, metadata, score),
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

  Future<void> _showPreview(BuildContext context, String metadata, num? score) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                recipe.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(metadata),
              if (score != null) Text('Health score ${_number(score)}/100'),
              if (recipe.diets.isNotEmpty)
                Text(recipe.diets.map(_capitalize).join(' · ')),
              if (recipe.nutrients.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Nutrition per serving',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final nutrient in recipe.nutrients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('${nutrient.name} · ${_quantity(nutrient)}'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeCover extends StatelessWidget {
  const _RecipeCover({required this.recipe});

  final DiscoveredRecipe recipe;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final url = Uri.tryParse(recipe.imageUrl ?? '');
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 212,
        child: ColoredBox(
          color: colors.secondaryContainer,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url != null &&
                  url.hasAuthority &&
                  (url.scheme == 'https' || url.scheme == 'http'))
                Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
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
                end: 14,
                top: 14,
                child: SvgPicture.asset(
                  '$recipeDiscoverAssets/${recipe.savedId == null ? 'bookmark' : 'bookmarked'}.svg',
                  semanticsLabel: recipe.savedId == null
                      ? 'Not saved'
                      : 'Saved',
                ),
              ),
            ],
          ),
        ),
      ),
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
