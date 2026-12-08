import 'package:hef_mobile/models/product.dart';
import 'package:material_ui/material_ui.dart';

Color scoreColorForGrade(String grade) {
  switch (grade.toLowerCase()) {
    case 'a':
      return const Color(0xFF4FC67B);
    case 'b':
      return const Color(0xFFB5E07A);
    case 'c':
      return const Color(0xFFF5D36C);
    case 'd':
      return const Color(0xFFFBAD72);
    case 'e':
      return const Color(0xFFE96D62);
    default:
      return const Color(0xFFD9E2D6);
  }
}

Color scoreForegroundForGrade(String grade) {
  if (grade.isEmpty) return const Color(0xFF617064);
  return const Color(0xFF183325);
}

class ScoreBadge extends StatelessWidget {
  const ScoreBadge({
    super.key,
    required this.label,
    required this.grade,
  });

  final String label;
  final String grade;

  @override
  Widget build(BuildContext context) {
    final displayGrade = grade.isEmpty ? '?' : grade.toUpperCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scoreColorForGrade(grade),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label $displayGrade',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: scoreForegroundForGrade(grade),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ScoreScaleBar extends StatelessWidget {
  const ScoreScaleBar({
    super.key,
    required this.title,
    required this.grade,
    required this.summary,
  });

  final String title;
  final String grade;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = grade.toLowerCase();
    final displayGrade = active.isEmpty ? '?' : active.toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scoreColorForGrade(active),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  displayGrade,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scoreForegroundForGrade(active),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final item in ProductGrades.all)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: EdgeInsets.symmetric(
                      vertical: item == active ? 8 : 5,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scoreColorForGrade(item).withValues(
                        alpha: item == active ? 1.0 : 0.35,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: item == active
                          ? Border.all(color: colors.onSurface, width: 1.5)
                          : null,
                    ),
                    child: Text(
                      item.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xFF183325),
                        fontWeight: item == active
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class OpenFoodFactsAttribution extends StatelessWidget {
  const OpenFoodFactsAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        'Product data sourced from Open Food Facts (ODbL).',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
