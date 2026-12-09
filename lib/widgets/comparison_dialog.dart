import 'package:material_ui/material_ui.dart';

ButtonStyle comparisonDeleteStyle(BuildContext context) =>
    FilledButton.styleFrom(
      backgroundColor: const Color(0xffeb745f),
      foregroundColor: const Color(0xff21352a),
    );

InputDecoration comparisonInput(
  BuildContext context,
  String hint, {
  bool search = false,
}) {
  final theme = Theme.of(context);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(32),
    borderSide: BorderSide(color: theme.colorScheme.outline),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: theme.textTheme.bodyMedium?.copyWith(
      fontFamily: 'SourceSans3',
      letterSpacing: 0,
      color: theme.colorScheme.onSurfaceVariant,
    ),
    filled: true,
    fillColor: theme.scaffoldBackgroundColor,
    prefixIcon: search ? const Icon(Icons.search, size: 20) : null,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: border,
    enabledBorder: border,
  );
}

class ComparisonTheme extends StatelessWidget {
  const ComparisonTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = const TextStyle(
      fontFamily: 'SourceSans3',
      fontSize: 14,
      fontWeight: FontWeight.w500,
    );
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            textStyle: labels,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            textStyle: labels,
            foregroundColor: theme.colorScheme.onSurface,
            backgroundColor: theme.colorScheme.surface,
            side: BorderSide(color: theme.colorScheme.outline),
          ),
        ),
      ),
      child: child,
    );
  }
}

class ComparisonDialog extends StatelessWidget {
  const ComparisonDialog({
    super.key,
    required this.title,
    required this.child,
    this.width = 360,
  });
  final String title;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      constraints: BoxConstraints(maxWidth: width),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
