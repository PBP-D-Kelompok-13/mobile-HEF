import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:hef_mobile/widgets/product_score_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.barcode,
    this.initialProduct,
  });

  final String barcode;
  final Product? initialProduct;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product? _product;
  bool _loading = true;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _product == null;
      _error = null;
    });
    try {
      final fetched = await context.read<ProductApi>().detail(widget.barcode);
      if (!mounted) return;
      setState(() {
        _product = fetched;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.userMessage;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load product details.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleBookmark() async {
    final product = _product;
    if (product == null) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!context.read<AuthState>().isLoggedIn) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please log in to save products.')),
      );
      return;
    }

    try {
      final result = await context.read<ProductApi>().toggleBookmark(
        product.barcode,
      );
      if (!mounted) return;
      setState(() {
        _product = product.copyWith(isSaved: result.saved);
        _changed = true;
      });
      final message = result.message.isNotEmpty
          ? result.message
          : (result.saved
                ? 'Saved ${product.name}.'
                : 'Removed ${product.name} from saved.');
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.userMessage)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not update bookmark.')),
      );
    }
  }

  Future<void> _openEdit() async {
    final product = _product;
    if (product == null) return;
    final updated = await Navigator.of(
      context,
    ).pushNamed(AppRoutes.productForm, arguments: product);
    if (updated != null && mounted) {
      _changed = true;
      await _load();
    }
  }

  Future<void> _confirmDelete() async {
    final product = _product;
    if (product == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('${product.name} will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirm_delete_product'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ProductApi>().delete(product.barcode);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Product successfully deleted.')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.userMessage)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete product.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    final product = _product;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Product Detail'),
          actions: [
            if (product != null)
              IconButton(
                key: const Key('detail_bookmark_button'),
                tooltip: product.isSaved ? 'Remove bookmark' : 'Save product',
                onPressed: _toggleBookmark,
                icon: Icon(
                  product.isSaved ? Icons.bookmark : Icons.bookmark_border,
                ),
              ),
            if (product != null && product.canManage) ...[
              IconButton(
                key: const Key('detail_edit_button'),
                tooltip: 'Edit product',
                onPressed: _openEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: const Key('detail_delete_button'),
                tooltip: 'Delete product',
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : product == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error ?? 'Product not found.'),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HeaderCard(product: product),
                      const SizedBox(height: 16),
                      ScoreScaleBar(
                        title: 'Eco-Score',
                        grade: product.ecoGrade,
                        summary: product.ecoSummary,
                      ),
                      const SizedBox(height: 12),
                      ScoreScaleBar(
                        title: 'Nutri-Score',
                        grade: product.nutriGrade,
                        summary: product.nutriSummary,
                      ),
                      const SizedBox(height: 16),
                      if (!isLoggedIn)
                        _LoginGateBanner(
                          onLogin: () async {
                            await Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.login);
                            if (mounted) await _load();
                          },
                        )
                      else ...[
                        _NutritionCard(product: product),
                        const SizedBox(height: 16),
                        _Co2Card(product: product),
                        const SizedBox(height: 16),
                        _IngredientsCard(product: product),
                      ],
                      const OpenFoodFactsAttribution(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final meta = [
      if (product.brand.isNotEmpty) product.brand,
      if (product.quantity.isNotEmpty) product.quantity,
      product.category,
    ];

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 88,
                  height: 88,
                  color: colors.secondaryContainer.withValues(alpha: 0.5),
                  child: product.imageUrl.isEmpty
                      ? Icon(
                          Icons.eco_outlined,
                          size: 36,
                          color: colors.primary,
                        )
                      : Image.network(
                          product.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.eco_outlined,
                            size: 36,
                            color: colors.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        meta.join(' · '),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'Barcode: ${product.barcode}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(product.description, style: theme.textTheme.bodyMedium),
          ],
          if (product.labels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in product.labels)
                  Chip(
                    label: Text(label),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LoginGateBanner extends StatelessWidget {
  const _LoginGateBanner({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Full Product Breakdown',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Log in to see full nutrition facts, CO2 lifecycle breakdown, ingredients, and allergen alerts.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('detail_login_cta'),
            onPressed: onLogin,
            child: const Text('Log In to Unlock'),
          ),
        ],
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.product});

  final Product product;

  String _formatVal(double? value, String unit) {
    if (value == null) return '-';
    final text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return '$text $unit';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rows = <(String, String, String)>[
      ('Calories', _formatVal(product.calories100g, 'kcal'), ''),
      ('Sugars', _formatVal(product.sugars100g, 'g'), product.sugarsLevel),
      ('Salt', _formatVal(product.salt100g, 'g'), product.saltLevel),
      ('Fat', _formatVal(product.fat100g, 'g'), product.fatLevel),
      ('Fiber', _formatVal(product.fiber100g, 'g'), ''),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nutrition Facts (per 100g)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final (label, value, level) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Text(label)),
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (level.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _LevelChip(level: level),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final bg = switch (level) {
      'low' => const Color(0xFF4FC67B),
      'moderate' => const Color(0xFFF5D36C),
      'high' => const Color(0xFFE96D62),
      _ => const Color(0xFFD9E2D6),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        level[0].toUpperCase() + level.substring(1),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: const Color(0xFF183325),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Co2Card extends StatelessWidget {
  const _Co2Card({required this.product});

  final Product product;

  Color _toneColor(String tone) {
    return switch (tone) {
      'citrus' => const Color(0xFFE6B95C),
      'watermelon' => const Color(0xFFE97560),
      _ => const Color(0xFF32694A),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final parts = product.co2Parts;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Environmental Impact',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.co2Kg != null
                ? 'Carbon footprint: ${product.co2Kg!.toStringAsFixed(2)} kg CO2e / 100g'
                : 'Carbon footprint data not available.',
            style: theme.textTheme.bodyMedium,
          ),
          if (parts.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final part in parts) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(part.label, style: theme.textTheme.bodySmall),
                  Text(
                    '${part.pct.toStringAsFixed(1)}%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (part.pct / 100).clamp(0.0, 1.0),
                  minHeight: 8,
                  color: _toneColor(part.tone),
                  backgroundColor: colors.outline.withValues(alpha: 0.4),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            'Origin: ${product.origin.isNotEmpty ? product.origin : "Location not specified"}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Packaging: ${product.packaging.isNotEmpty ? product.packaging : "Standard packaging"}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ingredients & Allergens',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.ingredients.isNotEmpty
                ? product.ingredients
                : 'Ingredients list not available.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.errorContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Allergen Info',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.allergens.isNotEmpty
                      ? product.allergens
                      : 'None reported.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'NOVA food processing group',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            product.novaLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
