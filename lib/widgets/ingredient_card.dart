import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:material_ui/material_ui.dart';

class IngredientCard extends StatelessWidget {
  const IngredientCard({
    required this.ingredient,
    required this.onEdit,
    required this.onDelete,
    this.today,
    super.key,
  });

  final Ingredient ingredient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Overridable for tests.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.extension<HefAccentColors>();
    final expired = ingredient.isExpired(today: today);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Thumbnail(
            imageUrl: ingredient.imageUrl,
            background: accent?.pink ?? scheme.secondaryContainer,
            iconColor: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ingredient.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ingredient.category,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Quantity: ${ingredient.displayQuantity}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    ingredient.expiryLabel(today: today),
                    key: Key('ingredient_expiry_${ingredient.id}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: expired ? Colors.red.shade700 : scheme.onSurface,
                      fontWeight: expired ? FontWeight.w700 : null,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: Key('ingredient_edit_${ingredient.id}'),
                        onPressed: onEdit,
                        style: _buttonStyle(
                          scheme.secondaryContainer,
                          scheme.onSurface,
                        ),
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        key: Key('ingredient_delete_${ingredient.id}'),
                        onPressed: onDelete,
                        style: _buttonStyle(
                          accent?.orange ?? const Color(0xFFFF6B5E),
                          const Color(0xFF21352A),
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _buttonStyle(Color background, Color foreground) {
    return FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 13),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.imageUrl,
    required this.background,
    required this.iconColor,
  });

  final String? imageUrl;
  final Color background;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.category_outlined,
      size: 48,
      color: iconColor,
    );
    final url = imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 112,
        height: 112,
        color: background,
        alignment: Alignment.center,
        child: (url == null || url.isEmpty)
            ? placeholder
            : Image.network(
                url,
                width: 112,
                height: 112,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
