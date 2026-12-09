import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProfileProductShelfCard extends StatefulWidget {
  const ProfileProductShelfCard({super.key, required this.backgroundColor});

  final Color backgroundColor;

  @override
  State<ProfileProductShelfCard> createState() =>
      _ProfileProductShelfCardState();
}

class _ProfileProductShelfCardState extends State<ProfileProductShelfCard> {
  late Future<List<Product>> _products;

  @override
  void initState() {
    super.initState();
    _products = _loadProducts();
  }

  Future<List<Product>> _loadProducts() async {
    final result = await context.read<ProductApi>().list(
      savedOnly: true,
      sort: 'newest',
    );
    return result.results.take(3).toList();
  }

  void _reload() {
    setState(() => _products = _loadProducts());
  }

  Future<void> _openShelf() async {
    await Navigator.of(context).pushNamed(AppRoutes.productShelf);
    if (mounted) _reload();
  }

  Future<void> _openProduct(Product product) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.productDetail, arguments: product);
    if (mounted) _reload();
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
                    'Products on Your Shelf',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 24 / 18,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('profile_product_shelf_view_all'),
                  onPressed: _openShelf,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: colors.primary,
                  ),
                  child: const Text(
                    'View all →',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Product>>(
              future: _products,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 72,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Row(
                    children: [
                      const Expanded(
                        child: Text('Could not load products on your shelf.'),
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  );
                }
                final products = snapshot.data ?? const <Product>[];
                if (products.isEmpty) {
                  return Text(
                    'Your shelf is empty. Save products to see them here.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var index = 0; index < products.length; index++) ...[
                      if (index > 0) const Divider(height: 16),
                      InkWell(
                        key: Key(
                          'profile_shelf_product_${products[index].barcode}',
                        ),
                        onTap: () => _openProduct(products[index]),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Icon(
                                Icons.bookmark,
                                size: 18,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  products[index].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
