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
      '${own ? 'Created' : 'Saved'} $date',
      ?(time == null ? null : '$time min'),
      '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
      ?(calories == null
          ? null
          : '${calories.amount.round()} ${calories.unit} per serving'),
      ?(score == null ? null : 'Health score ${score.round()}/100'),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              recipe.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              metadata.join(' · '),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final label in [
                  if (recipe.isDraft) 'Draft',
                  ...recipe.diets,
                  if (recipe.diets.isEmpty && !recipe.isDraft) 'No diet labels',
                ])
                  Chip(
                    label: Text(label, style: theme.textTheme.labelSmall),
                    backgroundColor: theme.scaffoldBackgroundColor,
                    shape: const StadiumBorder(),
                    side: BorderSide(color: colors.outline),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (!own)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: 32,
                    height: 32,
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
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (own && onEdit != null) ...[
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: onEdit,
                      child: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: onView,
                    child: const Text('View'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
