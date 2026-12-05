import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProfileSavedRecipesCard extends StatefulWidget {
  const ProfileSavedRecipesCard({
    super.key,
    required this.token,
    required this.backgroundColor,
  });

  final String token;
  final Color backgroundColor;

  @override
  State<ProfileSavedRecipesCard> createState() =>
      _ProfileSavedRecipesCardState();
}

class _ProfileSavedRecipesCardState extends State<ProfileSavedRecipesCard> {
  late Future<SavedRecipeSummary?> _latest;

  @override
  void initState() {
    super.initState();
    _latest = _loadLatest();
  }

  @override
  void didUpdateWidget(covariant ProfileSavedRecipesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token) _latest = _loadLatest();
  }

  Future<SavedRecipeSummary?> _loadLatest() async {
    final result = await context.read<ApiClient>().listSavedRecipes(
      token: widget.token,
      limit: 1,
    );
    return result.recipes.firstOrNull;
  }

  Future<void> _openSaved() async {
    await Navigator.of(context).pushNamed<void>(AppRoutes.recipeSaved);
    if (mounted) _refresh();
  }

  void _refresh() {
    final latest = _loadLatest();
    setState(() {
      _latest = latest;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Saved Recipes',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _openSaved,
                  child: const Text('View all →'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<SavedRecipeSummary?>(
              future: _latest,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Could not load saved recipes.'),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  );
                }
                final recipe = snapshot.data;
                if (recipe == null) return const Text('No saved recipes yet.');
                final labels = theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                );
                final date = MaterialLocalizations.of(context)
                    .formatShortDate(recipe.createdAt.toLocal());
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Recipe', style: labels),
                          const SizedBox(height: 6),
                          Text(recipe.title, style: theme.textTheme.bodyLarge),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Date added', style: labels),
                        const SizedBox(height: 6),
                        Text(date, style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
