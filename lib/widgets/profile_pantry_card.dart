import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// "Your Pantry" card for the profile page: the [limit] ingredients that
/// expire soonest, nearest date first, plus a "View all" link to the full
/// Food Inventory.
class ProfilePantryCard extends StatefulWidget {
  const ProfilePantryCard({
    required this.backgroundColor,
    this.limit = 3,
    super.key,
  });

  final Color backgroundColor;
  final int limit;

  @override
  State<ProfilePantryCard> createState() => _ProfilePantryCardState();
}

class _ProfilePantryCardState extends State<ProfilePantryCard> {
  late Future<List<Ingredient>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<Ingredient>> _fetch() async {
    final items = await context.read<IngredientApi>().list();
    return soonestExpiring(items, limit: widget.limit);
  }

  void _retry() {
    final future = _fetch();
    setState(() {
      _future = future;
    });
  }

  Future<void> _openInventory() async {
    await Navigator.of(context).pushNamed(AppRoutes.ingredients);
    // The user may have added, edited or deleted items.
    if (mounted) _retry();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your Pantry',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 24 / 18,
                  ),
                ),
              ),
              TextButton(
                key: const Key('profile_pantry_view_all'),
                onPressed: _openInventory,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: scheme.primary,
                ),
                child: const Text(
                  'View all →',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Ingredient>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 96,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return _Message(
                  text: 'Could not load your pantry.',
                  action: TextButton(
                    key: const Key('profile_pantry_retry'),
                    onPressed: _retry,
                    child: const Text('Retry'),
                  ),
                );
              }
              final items = snapshot.data ?? const <Ingredient>[];
              if (items.isEmpty) {
                return const _Message(
                  text:
                      'Your pantry is empty. Add ingredients to see what '
                      'expires first.',
                );
              }
              return Column(
                children: [for (final item in items) _PantryRow(item: item)],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PantryRow extends StatelessWidget {
  const _PantryRow({required this.item});

  final Ingredient item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      key: Key('profile_pantry_item_${item.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatShortDate(item.expirationDate),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 14,
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
