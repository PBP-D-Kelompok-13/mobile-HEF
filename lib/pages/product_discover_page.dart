import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:hef_mobile/widgets/barcode_scanner_sheet.dart';
import 'package:hef_mobile/widgets/product_card.dart';
import 'package:hef_mobile/widgets/product_score_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProductDiscoverPage extends StatefulWidget {
  const ProductDiscoverPage({
    super.key,
    this.openScannerOnStart = false,
    this.onScanBarcode,
    this.shelfOnly = false,
  });

  final bool openScannerOnStart;
  final Future<String?> Function(BuildContext context)? onScanBarcode;
  final bool shelfOnly;

  @override
  State<ProductDiscoverPage> createState() => _ProductDiscoverPageState();
}

class _ProductDiscoverPageState extends State<ProductDiscoverPage> {
  final _searchController = TextEditingController();

  List<Product> _products = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasNext = false;
  int _page = 1;
  String? _error;

  String _query = '';
  String _category = 'all';
  String _eco = '';
  String _nutri = '';
  bool _savedOnly = false;
  String _sort = 'eco';

  @override
  void initState() {
    super.initState();
    _savedOnly = widget.shelfOnly;
    _load(reset: true);
    if (widget.openScannerOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleScanBarcode();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    final api = context.read<ProductApi>();
    final nextPage = reset ? 1 : _page + 1;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final result = await api.list(
        query: _query,
        category: _category,
        eco: _eco,
        nutri: _nutri,
        savedOnly: _savedOnly,
        sort: _sort,
        page: nextPage,
      );
      if (!mounted) return;
      setState(() {
        _products = reset ? result.results : [..._products, ...result.results];
        _page = nextPage;
        _hasNext = result.hasNext;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.userMessage;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load products. Please try again.';
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _handleSearchSubmitted(String value) async {
    final trimmed = value.trim();
    if (isValidBarcode(trimmed)) {
      await _lookupAndOpen(trimmed);
      return;
    }
    _query = trimmed;
    await _load(reset: true);
  }

  Future<void> _handleScanBarcode() async {
    final scanner =
        widget.onScanBarcode ??
        (ctx) => showModalBottomSheet<String>(
          context: ctx,
          isScrollControlled: true,
          builder: (_) => const BarcodeScannerSheet(),
        );
    final code = await scanner(context);
    if (code == null || code.trim().isEmpty || !mounted) return;
    await _lookupAndOpen(code.trim());
  }

  Future<void> _lookupAndOpen(String barcode) async {
    final api = context.read<ProductApi>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final product = await api.lookupBarcode(barcode);
      if (!mounted) return;
      await _openDetail(product);
    } on ProductApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.userMessage)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Barcode $barcode was not found on Open Food Facts.'),
        ),
      );
    }
  }

  Future<void> _toggleBookmark(Product product) async {
    final auth = context.read<AuthState>();
    final messenger = ScaffoldMessenger.of(context);
    if (!auth.isLoggedIn) {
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
        _products = widget.shelfOnly && !result.saved
            ? _products
                  .where((item) => item.barcode != product.barcode)
                  .toList()
            : _products
                  .map(
                    (item) => item.barcode == product.barcode
                        ? item.copyWith(isSaved: result.saved)
                        : item,
                  )
                  .toList();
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

  Future<void> _openDetail(Product product) async {
    final changed = await Navigator.of(context)
        .pushNamed(AppRoutes.productDetail, arguments: product);
    if (changed == true && mounted) {
      await _load(reset: true);
    }
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context)
        .pushNamed(AppRoutes.productForm);
    if (created != null && mounted) {
      await _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.shelfOnly ? 'My Product Shelf' : 'Discover Products',
        ),
        actions: [
          IconButton(
            key: const Key('discover_scan_button'),
            tooltip: 'Scan barcode',
            onPressed: _handleScanBarcode,
            icon: const Icon(Icons.qr_code_scanner),
          ),
        ],
      ),
      floatingActionButton: isLoggedIn
          ? FloatingActionButton.extended(
              key: const Key('discover_add_product_button'),
              onPressed: _openCreateForm,
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('discover_search_field'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _handleSearchSubmitted,
                    decoration: InputDecoration(
                      hintText: 'Search name, brand, or barcode...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _query = '';
                                _load(reset: true);
                              },
                              icon: const Icon(Icons.clear),
                            ),
                      filled: true,
                      fillColor: colors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: colors.outline),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () =>
                      _handleSearchSubmitted(_searchController.text),
                  tooltip: 'Search',
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final cat in ['all', ...ProductCategories.all])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat == 'all' ? 'All' : cat),
                        selected: _category == cat,
                        onSelected: (_) {
                          setState(() => _category = cat);
                          _load(reset: true);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _GradeDropdown(
                  label: 'Eco',
                  value: _eco,
                  onChanged: (val) {
                    setState(() => _eco = val);
                    _load(reset: true);
                  },
                ),
                _GradeDropdown(
                  label: 'Nutri',
                  value: _nutri,
                  onChanged: (val) {
                    setState(() => _nutri = val);
                    _load(reset: true);
                  },
                ),
                DropdownButton<String>(
                  value: _sort,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'eco', child: Text('Best Eco')),
                    DropdownMenuItem(value: 'name', child: Text('Name A-Z')),
                    DropdownMenuItem(value: 'newest', child: Text('Newest')),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() => _sort = val);
                    _load(reset: true);
                  },
                ),
                if (isLoggedIn && !widget.shelfOnly)
                  FilterChip(
                    label: const Text('Saved'),
                    selected: _savedOnly,
                    onSelected: (selected) {
                      setState(() => _savedOnly = selected);
                      _load(reset: true);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _load(reset: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (_products.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    Icon(
                      Icons.eco_outlined,
                      size: 48,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    const Text('No products found.'),
                  ],
                ),
              )
            else ...[
              for (final product in _products) ...[
                ProductCard(
                  product: product,
                  onTap: () => _openDetail(product),
                  onToggleBookmark: () => _toggleBookmark(product),
                ),
                const SizedBox(height: 12),
              ],
              if (_hasNext)
                Center(
                  child: OutlinedButton(
                    key: const Key('discover_load_more'),
                    onPressed: _loadingMore ? null : () => _load(reset: false),
                    child: _loadingMore
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Load More'),
                  ),
                ),
            ],
            const OpenFoodFactsAttribution(),
          ],
        ),
      ),
    );
  }
}

class _GradeDropdown extends StatelessWidget {
  const _GradeDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<String>(
      value: value,
      underline: const SizedBox.shrink(),
      items: [
        DropdownMenuItem(value: '', child: Text('$label: All')),
        for (final g in ProductGrades.all)
          DropdownMenuItem(value: g, child: Text('$label: ${g.toUpperCase()}')),
      ],
      onChanged: (val) => onChanged(val ?? ''),
    );
  }
}
