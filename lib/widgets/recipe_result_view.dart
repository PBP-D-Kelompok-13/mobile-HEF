import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_discovery.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/widgets/recipe_photo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const recipeResultAssets = 'assets/images/recipe_result';

class RecipeResultView extends StatelessWidget {
  const RecipeResultView({
    super.key,
    required this.result,
    required this.isSaved,
    required this.bookmarkPending,
    required this.onBookmark,
    required this.onBack,
    this.eyebrow = 'From Spoonacular',
    this.backLabel = 'Back to results',
    this.actionLabel,
    this.photo,
    this.draft = false,
    this.onDelete,
  });

  final RecipeResult result;
  final bool isSaved;
  final bool bookmarkPending;
  final VoidCallback? onBookmark;
  final VoidCallback onBack;
  final String eyebrow;
  final String backLabel;
  final String? actionLabel;
  final Widget? photo;
  final bool draft;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final recipe = result.recipe;
    final calories = recipe.nutrient('Calories');
    final nutrients = [
      for (final name in ['Protein', 'Carbohydrates', 'Fat', 'Fiber'])
        ?recipe.nutrient(name),
    ];
    final minutes = recipe.readyInMinutes;
    final healthScore = recipe.healthScore;
    final metadata = [
      ?(minutes == null ? null : 'Ready in $minutes min'),
      '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
      ?(healthScore == null ? null : 'Health score ${_value(healthScore)}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(eyebrow, style: _muted(context)),
        const SizedBox(height: 8),
        Text(
          recipe.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(metadata.join(' · '), style: _muted(context)),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: onBack,
                child: Text(backLabel, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FilledButton(
                onPressed: bookmarkPending ? null : onBookmark,
                child: Text(
                  bookmarkPending
                      ? (isSaved ? 'Removing…' : 'Saving…')
                      : (actionLabel ??
                            (isSaved ? 'Remove bookmark' : 'Save recipe')),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _ResultSection(
          title: 'About this recipe',
          children: [
            photo ?? RecipePhoto(imageUrl: recipe.imageUrl, height: 250),
            if (draft)
              const Text(
                'Draft · Analyze the recipe to see nutrition and Health Score.',
              ),
            if (result.description.isNotEmpty)
              Text(result.description, style: theme.textTheme.bodyMedium),
            if (recipe.diets.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final diet in recipe.diets)
                    Chip(
                      label: Text(diet, style: theme.textTheme.labelSmall),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: theme.scaffoldBackgroundColor,
                      shape: const StadiumBorder(),
                      side: BorderSide(color: colors.outline),
                    ),
                ],
              ),
          ],
        ),
        if (recipe.healthScore case final score?) ...[
          const SizedBox(height: 24),
          _HealthScore(score: score),
        ],
        if (calories != null || result.caloricBreakdown.isNotEmpty) ...[
          const SizedBox(height: 24),
          _Calories(calories: calories, breakdown: result.caloricBreakdown),
        ],
        if (nutrients.isNotEmpty) ...[
          const SizedBox(height: 24),
          _ResultSection(
            title: 'Nutrition per serving',
            subtitle: 'Per serving · Spoonacular estimate',
            children: [_NutrientGrid(nutrients: nutrients)],
          ),
        ],
        if (result.ingredients.isNotEmpty) ...[
          const SizedBox(height: 24),
          _ResultSection(
            title: 'Ingredients',
            hint:
                '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
            children: [
              Column(
                children: [
                  for (final (index, ingredient)
                      in result.ingredients.indexed) ...[
                    if (index != 0) Divider(height: 1, color: colors.outline),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(ingredient.name)),
                          if (_ingredientAmount(ingredient)
                              case final amount?) ...[
                            const SizedBox(width: 12),
                            Text(amount),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
        if (result.steps.isNotEmpty || result.sourceUrl != null) ...[
          const SizedBox(height: 24),
          _ResultSection(
            title: 'Instructions',
            hint:
                '${result.steps.length} ${result.steps.length == 1 ? 'step' : 'steps'}',
            children: [
              for (final (index, step) in result.steps.indexed)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${index + 1}',
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(step)),
                  ],
                ),
              if (result.sourceUrl case final source?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => _openSource(context, source),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text('View original recipe →'),
                  ),
                ),
            ],
          ),
        ],
        if (onDelete != null) ...[
          const SizedBox(height: 20),
          TextButton(
            onPressed: bookmarkPending ? null : onDelete,
            child: const Text('Delete recipe'),
          ),
        ],
      ],
    );
  }

  Future<void> _openSource(BuildContext context, Uri source) async {
    try {
      if (await launchUrl(source, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // Report the failure in the current recipe screen.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the original recipe.')),
      );
    }
  }
}

class _ResultSection extends StatelessWidget {
  const _ResultSection({
    required this.title,
    required this.children,
    this.hint,
    this.subtitle,
  });

  final String title;
  final String? hint;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (hint case final hint?) Text(hint, style: _muted(context)),
              ],
            ),
            if (subtitle case final subtitle?)
              Text(subtitle, style: _muted(context)),
            for (final child in children) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

class _HealthScore extends StatelessWidget {
  const _HealthScore({required this.score});

  final num score;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _ResultSection(
      title: 'Health score',
      hint: 'Spoonacular',
      children: [
        _LargeValue(value: _value(score), unit: '/100', color: colors.primary),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (score / 100).clamp(0, 1).toDouble(),
            minHeight: 10,
            color: colors.primary,
            backgroundColor: colors.secondaryContainer,
            semanticsLabel: 'Health score',
            semanticsValue: _value(score.clamp(0, 100)),
          ),
        ),
        Text(
          'Spoonacular’s Health Score reflects the nutritional profile. '
          'The scale runs from 0 to 100, with higher scores indicating a stronger nutritional profile.',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Calories extends StatelessWidget {
  const _Calories({required this.calories, required this.breakdown});

  final RecipeNutrient? calories;
  final List<({String label, num percent})> breakdown;

  static const _colors = {
    'Protein': Color(0xffe6b95c),
    'Fat': Color(0xffe97560),
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _ResultSection(
      title: 'Calories per serving',
      children: [
        if (calories case final nutrient?)
          _LargeValue(value: _value(nutrient.amount), unit: nutrient.unit),
        if (breakdown.isNotEmpty) ...[
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in breakdown)
                      Expanded(
                        flex: (item.percent * 10).round().clamp(1, 1000),
                        child: ColoredBox(
                          color: _colors[item.label] ?? colors.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final item in breakdown)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      '$recipeResultAssets/${item.label.toLowerCase()}-legend.svg',
                      colorFilter: item.label == 'Carbs'
                          ? ColorFilter.mode(colors.primary, BlendMode.srcIn)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${item.label} ${_value(item.percent)}%',
                      style: _muted(context),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _NutrientGrid extends StatelessWidget {
  const _NutrientGrid({required this.nutrients});

  final List<RecipeNutrient> nutrients;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tileWidth = width >= 260 ? (width - 16) / 2 : width;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final nutrient in nutrients)
              SizedBox(
                width: tileWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nutrient.name, style: _muted(context)),
                        const SizedBox(height: 8),
                        _LargeValue(
                          value: _value(nutrient.amount),
                          unit: nutrient.unit,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LargeValue extends StatelessWidget {
  const _LargeValue({required this.value, required this.unit, this.color});

  final String value;
  final String unit;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (unit.isNotEmpty) Text(unit, style: _muted(context)),
      ],
    );
  }
}

TextStyle? _muted(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.labelMedium?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
}

String _value(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);

String? _ingredientAmount(RecipeIngredient ingredient) {
  final unit = ingredient.unit?.trim() ?? '';
  final amount = ingredient.amount;
  if (amount != null) return '${_value(amount)} $unit'.trimRight();
  return unit.isEmpty ? null : unit;
}
