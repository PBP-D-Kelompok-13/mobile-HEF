import 'package:material_ui/material_ui.dart';

class RecipeEditorPanel extends StatelessWidget {
  const RecipeEditorPanel({
    super.key,
    required this.title,
    this.hint,
    this.highlight = false,
    required this.children,
  });

  final String title;
  final String? hint;
  final bool highlight;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlight ? colors.secondaryContainer : colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            if (hint case final text?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  text,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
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

InputDecoration recipeEditorField(
  BuildContext context,
  String hint, {
  bool multiline = false,
}) {
  final colors = Theme.of(context).colorScheme;
  final radius = BorderRadius.circular(multiline ? 14 : 999);
  return InputDecoration(
    hintText: hint,
    counterText: '',
    isDense: true,
    hintStyle: Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: colors.onSurfaceVariant),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(borderRadius: radius),
    enabledBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: colors.outline),
    ),
  );
}
