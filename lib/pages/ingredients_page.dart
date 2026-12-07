import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:hef_mobile/widgets/ingredient_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Food Inventory: lists the user's ingredients with search + category filter.
class IngredientsPage extends StatefulWidget {
  const IngredientsPage({super.key});

  @override
  State<IngredientsPage> createState() => _IngredientsPageState();
}

class _IngredientsPageState extends State<IngredientsPage> {
  static const String _allCategories = 'All';

  List<Ingredient> _ingredients = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  String _category = _allCategories;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<IngredientApi>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await api.list();
      if (!mounted) return;
      setState(() {
        _ingredients = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your ingredients.';
        _loading = false;
      });
    }
  }

  List<Ingredient> get _visible {
    final query = _query.trim().toLowerCase();
    return _ingredients.where((item) {
      final matchesCategory =
          _category == _allCategories || item.category == _category;
      final matchesQuery =
          query.isEmpty || item.name.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Future<void> _openForm({Ingredient? ingredient}) async {
    final saved = await Navigator.of(context)
        .pushNamed(AppRoutes.ingredientForm, arguments: ingredient);
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _confirmDelete(Ingredient ingredient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete ingredient?'),
        content: Text(
          '${ingredient.name} will be removed from your inventory.',
        ),
        actions: [
          TextButton(
            key: const Key('cancel_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirm_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final api = context.read<IngredientApi>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.delete(ingredient.id);
      if (!mounted) return;
      setState(() {
        _ingredients = _ingredients
            .where((i) => i.id != ingredient.id)
            .toList();
      });
      messenger.showSnackBar(
        SnackBar(content: Text('${ingredient.name} deleted')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete the ingredient.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Food Inventory',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Manage your household ingredients to reduce food waste',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSearchField(context),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildCategoryFilter(context)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: FilledButton(
                          key: const Key('add_ingredient_button'),
                          onPressed: () => _openForm(),
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            minimumSize: const Size(0, 46),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Add Ingredient'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: scheme.outline),
    );

    return TextField(
      key: const Key('ingredient_search_field'),
      onChanged: (value) => setState(() => _query = value),
      decoration: InputDecoration(
        hintText: 'Search food ingredients',
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: const Key('ingredient_category_filter'),
          value: _category,
          isExpanded: true,
          borderRadius: BorderRadius.circular(18),
          items: [
            for (final category in [
              _allCategories,
              ...IngredientCategories.all,
            ])
              DropdownMenuItem(value: category, child: Text(category)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _category = value);
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('retry_button'),
              onPressed: _load,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final items = _visible;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _ingredients.isEmpty
                ? 'No ingredients yet. Tap "Add Ingredient" to get started.'
                : 'No ingredients match your search.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final ingredient = items[index];
          return IngredientCard(
            key: Key('ingredient_card_${ingredient.id}'),
            ingredient: ingredient,
            onEdit: () => _openForm(ingredient: ingredient),
            onDelete: () => _confirmDelete(ingredient),
          );
        },
      ),
    );
  }
}
