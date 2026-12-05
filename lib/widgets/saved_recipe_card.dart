import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:material_ui/material_ui.dart';

const recipeSavedAssets = 'assets/images/recipe_saved';

class SavedRecipeCard extends StatelessWidget {
  const SavedRecipeCard({
    super.key,
    required this.recipe,
    required this.onView,
    this.onEdit,
  });

  final SavedRecipeSummary recipe;
  final VoidCallback onView;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final own = recipe.source == SavedRecipeSource.own;
    final calories = recipe.nutrient('Calories');
    final score = recipe.healthScore;
    final time = recipe.readyInMinutes;
    final date = MaterialLocalizations.of(context)
        .formatShortDate(recipe.createdAt.toLocal());
    final metadata = [
      ?(time == null ? null : '$time min'),
      '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
      ?(calories == null
          ? null
          : '${calories.amount.round()} ${calories.unit} per serving'),
      ?(score == null ? null : 'Health score ${score.round()}/100'),
    ];
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      height: 1.45,
    );
    final label = theme.textTheme.labelMedium;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    recipe.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
                if (!own) ...[
                  const SizedBox(width: 10),
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      '$recipeSavedAssets/bookmark.svg',
                      semanticsLabel: 'Bookmarked',
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text('${own ? 'Created' : 'Saved'} $date', style: muted),
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                for (final value in metadata) Text(value, style: muted),
              ],
            ),
            if (recipe.isDraft || recipe.diets.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (recipe.isDraft)
                    _RecipeTag(
                      text: 'Draft',
                      background: colors.secondaryContainer,
                    ),
                  for (final diet in recipe.diets)
                    _RecipeTag(
                      text: diet.isEmpty
                          ? diet
                          : '${diet[0].toUpperCase()}${diet.substring(1)}',
                      background: theme.scaffoldBackgroundColor,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (own && onEdit != null)
                  TextButton(
                    onPressed: onEdit,
                    style: TextButton.styleFrom(textStyle: label),
                    child: const Text('Edit'),
                  ),
                const SizedBox(width: 6),
                FilledButton.tonal(
                  onPressed: onView,
                  style: FilledButton.styleFrom(
                    textStyle: label,
                    minimumSize: const Size(84, 40),
                  ),
                  child: const Text('View'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeTag extends StatelessWidget {
  const _RecipeTag({required this.text, required this.background});

  final String text;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(text, style: theme.textTheme.labelSmall),
      ),
    );
  }
}
