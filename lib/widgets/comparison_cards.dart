import 'package:hef_mobile/models/compare_product.dart';
import 'package:material_ui/material_ui.dart';

class ComparisonCard extends StatelessWidget {
  const ComparisonCard({
    super.key,
    required this.child,
    this.padding = 16,
    this.radius = 16,
  });
  final Widget child;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
  }
}

class ProductIdentity extends StatelessWidget {
  const ProductIdentity(this.product, {super.key, this.size = 64});
  final double size;
  final CompareProduct product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final uri = Uri.tryParse(product.imageUrl);
    final placeholder = Image.asset(
      'assets/images/compare_product_placeholder.png',
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: size,
            height: size,
            color: const Color(0xffede7f0),
            child:
                uri != null && (uri.scheme == 'https' || uri.scheme == 'http')
                ? Image.network(
                    product.imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => placeholder,
                  )
                : placeholder,
          ),
        ),
        SizedBox(width: size == 64 ? 20 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: size == 64 ? 18 : 16,
                  letterSpacing: 0,
                  color: size == 64
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
              if (product.details.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(product.details, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ComparisonScores extends StatelessWidget {
  const ComparisonScores(this.products, {super.key, this.action});
  final List<CompareProduct> products;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ComparisonCard(
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Scores at a glance',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Swipe the table sideways to see all products →',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const FixedColumnWidth(162),
              children: [
                TableRow(
                  children: [
                    for (final p in products)
                      Padding(
                        padding: const EdgeInsets.only(right: 12, bottom: 24),
                        child: Text(
                          p.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                TableRow(
                  children: [
                    for (final p in products)
                      Padding(
                        padding: const EdgeInsets.only(right: 12, bottom: 24),
                        child: Text(
                          p.details,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
                for (final eco in [true, false])
                  TableRow(
                    children: [
                      for (final p in products)
                        Padding(
                          padding: const EdgeInsets.only(right: 12, bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (eco) const Divider(),
                              Text(
                                eco ? 'Eco-Score' : 'Nutri-Score',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                eco
                                    ? 'Environmental impact'
                                    : 'Nutritional quality',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 6),
                              _Grade(eco ? p.ecoGrade : p.nutriGrade),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Source: Open Food Facts', style: theme.textTheme.bodySmall),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class _Grade extends StatelessWidget {
  const _Grade(this.value);
  final String? value;
  @override
  Widget build(BuildContext context) {
    final background = switch (value) {
      'A' => const Color(0xff4fc67b),
      'B' => const Color(0xffb5e07a),
      'C' => const Color(0xffffda75),
      'D' => const Color(0xffffab73),
      'E' => const Color(0xffff8f82),
      _ => const Color(0xffe4e6e2),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: 'SourceSans3',
          color: Color(0xff21352a),
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.25,
        ),
        child: Row(
          children: [
            Text(
              value ?? '—',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Text(value == null ? 'Not available' : 'Grade provided'),
            ),
          ],
        ),
      ),
    );
  }
}
