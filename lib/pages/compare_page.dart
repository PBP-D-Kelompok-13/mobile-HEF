import 'package:hef_mobile/widgets/comparison_dialog.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;

import 'package:hef_mobile/models/compare_product.dart';
import 'package:hef_mobile/pages/saved_comparisons_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/widgets/comparison_cards.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ComparePage extends StatefulWidget {
  const ComparePage({super.key});
  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  final _slots = List<CompareProduct?>.filled(3, null);
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _saved() async {
    final selection = await Navigator.push<List<CompareProduct>>(
      context,
      MaterialPageRoute(builder: (_) => const SavedComparisonsPage()),
    );
    if (!mounted || selection == null) return;
    setState(() {
      _slots.fillRange(0, 3, null);
      _slots.setAll(0, selection);
      _showScores = selection.length >= 2;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool _showScores = false;
  bool _saving = false;
  List<CompareProduct> get _products =>
      _slots.whereType<CompareProduct>().toList();

  bool _comparing = false;

  Future<void> _compare() async {
    if (_comparing) return;
    final selection = List.of(_slots);
    final barcodes = _products.map((product) => product.barcode).toList();
    setState(() => _comparing = true);
    try {
      final products = await context.read<ApiClient>().compareProducts(
        barcodes,
      );
      if (!mounted || !listEquals(selection, _slots)) return;
      if (!listEquals(products.map((p) => p.barcode).toList(), barcodes)) {
        throw const FormatException('Unexpected comparison products.');
      }
      final refreshed = products.iterator;
      setState(() {
        for (var i = 0; i < _slots.length; i++) {
          if (_slots[i] != null && refreshed.moveNext()) {
            _slots[i] = refreshed.current;
          }
        }
        _showScores = true;
      });
    } catch (_) {
      if (mounted && listEquals(selection, _slots)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not compare these products. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _comparing = false);
    }
  }

  Future<void> _pick(int slot) async {
    final selected = _products.map((p) => p.barcode).toSet();
    final product = await showDialog<CompareProduct>(
      context: context,
      builder: (_) =>
          ComparisonTheme(child: _ProductPicker(selected: selected)),
    );
    if (mounted && product != null) _setSlot(slot, product);
  }

  void _setSlot(int slot, CompareProduct? product) {
    setState(() {
      _slots[slot] = product;
      _showScores = false;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final snapshot = _products;
    setState(() => _saving = true);
    try {
      final title = await comparisonTitleDialog(
        context,
        count: snapshot.length,
      );
      if (!mounted || title == null) return;
      final store = await comparisonStoreFor(context);
      await store.save(title, snapshot);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Comparison saved.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save comparison. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final products = _products;
    return ComparisonTheme(
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(
                'Compare Products',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 26,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Compare 2–3 products to understand their environmental impact and nutrition.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.35,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.tonal(
                onPressed: _saved,
                child: const Text('Saved comparisons'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.surface,
                  side: BorderSide(color: colors.outline),
                ),
                onPressed: products.isEmpty
                    ? null
                    : () => setState(() {
                        _slots.fillRange(0, 3, null);
                        _showScores = false;
                      }),
                child: const Text('Clear selection'),
              ),
              const SizedBox(height: 12),
              Text('Product data · Discover', style: theme.textTheme.bodySmall),
              const SizedBox(height: 32),
              for (var i = 0; i < 3; i++) ...[
                ComparisonCard(
                  radius: 20,
                  padding: 20,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 136),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_slots[i] case final product?) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ProductIdentity(product),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonal(
                                  onPressed: () => _pick(i),
                                  child: const Text('Replace'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.outlined(
                                tooltip: 'Remove ${product.name}',
                                onPressed: () => _setSlot(i, null),
                                icon: const Icon(Icons.close, size: 16),
                              ),
                            ],
                          ),
                        ] else ...[
                          Row(
                            children: [
                              Icon(Icons.add, color: colors.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  i == 2
                                      ? 'Add a third product'
                                      : 'Choose a product',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            i == 2
                                ? 'Optional · compare up to three different products'
                                : 'Choose a product from Discover.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _pick(i),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add product'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 18),
              Text(
                '${products.length} of 3 products',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose at least 2 different products. Maximum 3.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: products.length < 2 || _comparing ? null : _compare,
                child: const Text('Compare products'),
              ),
              if (_showScores) ...[
                const SizedBox(height: 32),
                ComparisonScores(
                  products,
                  action: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Save comparison'),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Eco-Score',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Describes environmental impact. It does not tell you how healthy a product is.',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nutri-Score',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Describes nutritional quality. If a score is missing, we show “Not available”, never zero.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text('© HEF 2026', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductPicker extends StatefulWidget {
  const _ProductPicker({required this.selected});

  final Set<String> selected;

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  final _search = TextEditingController();
  String _query = '';
  late Future<List<CompareProduct>> _results;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _results = context.read<ApiClient>().searchCompareProducts('');
  }

  void _refresh() {
    _debounce?.cancel();
    final results = context.read<ApiClient>().searchCompareProducts(_query);
    setState(() {
      _results = results;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget option(CompareProduct product) {
      final chosen = widget.selected.contains(product.barcode);
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProductIdentity(product, size: 48),
            const SizedBox(height: 10),
            FilledButton.tonal(
              onPressed: chosen ? null : () => Navigator.pop(context, product),
              child: Text('Select ${product.name}'),
            ),
          ],
        ),
      );
    }

    return ComparisonDialog(
      title: 'Choose a product',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Select a different product for each slot.'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  decoration: comparisonInput(
                    context,
                    'Search name or barcode',
                    search: true,
                  ),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _refresh(),
                  onChanged: (value) {
                    setState(() => _query = value);
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 300),
                      _refresh,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 16),
                onPressed: () {
                  _search.clear();
                  _query = '';
                  _refresh();
                },
              ),
            ],
          ),
          const SizedBox(height: 32),
          FutureBuilder<List<CompareProduct>>(
            future: _results,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Column(
                  children: [
                    const Text('Could not load the product catalog.'),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  ],
                );
              }
              final live = snapshot.requireData;
              if (live.isEmpty) {
                return const Text('No products found.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final product in live) option(product)],
              );
            },
          ),
          const SizedBox(height: 8),
          Text('Products from Discover.', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
