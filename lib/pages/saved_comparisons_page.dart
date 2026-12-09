import 'package:hef_mobile/models/compare_product.dart';
import 'package:hef_mobile/widgets/comparison_dialog.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/comparison_store.dart';
import 'package:hef_mobile/widgets/comparison_cards.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<ComparisonStore> comparisonStoreFor(BuildContext context) async {
  final api = context.read<ApiClient>();
  final token = context.read<AuthState>().token;
  if (token == null) throw StateError('Sign in to view comparisons.');
  final user = await api.getUserProfile(token: token);
  return ComparisonStore(api.baseUrl, user.id?.toString() ?? user.username);
}

Future<String?> comparisonTitleDialog(
  BuildContext context, {
  required int count,
  String? previous,
}) async {
  var title = previous ?? '';
  final edit = previous != null;
  return showDialog<String>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) {
        final submit = title.isEmpty
            ? null
            : () => Navigator.pop(dialog, title);
        return ComparisonTheme(
          child: ComparisonDialog(
            title: edit ? 'Edit comparison' : 'Save comparison',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Keep this comparison in your saved list.'),
                const SizedBox(height: 20),
                const Text('Comparison title'),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: previous ?? '',
                  maxLength: 120,
                  buildCounter: (
                    context, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) => null,
                  decoration: comparisonInput(context, 'Comparison title'),
                  onChanged: (value) => update(() => title = value.trim()),
                  onFieldSubmitted: (_) => submit?.call(),
                ),
                const SizedBox(height: 16),
                Text('$count of 3 products'),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Cancel'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: submit,
                  child: Text(edit ? 'Save changes' : 'Save comparison'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class SavedComparisonsPage extends StatefulWidget {
  const SavedComparisonsPage({super.key});
  @override
  State<SavedComparisonsPage> createState() => _SavedComparisonsPageState();
}

class _SavedComparisonsPageState extends State<SavedComparisonsPage> {
  late Future<List<SavedProductComparison>> _records;
  ComparisonStore? _store;
  String _query = '';
  int? _count;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _records = _load();
  }

  Future<List<SavedProductComparison>> _load() async {
    final store = _store ??= await comparisonStoreFor(context);
    return store.all();
  }

  void _refresh() {
    final next = _load();
    setState(() {
      _records = next;
    });
  }

  Future<void> _edit(SavedProductComparison item, {bool remove = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (remove) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => ComparisonTheme(
            child: ComparisonDialog(
              title: 'Delete comparison?',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.title,
                    style: Theme.of(dialog).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'This comparison will be removed from your saved list.',
                  ),
                  const SizedBox(height: 18),
                  FilledButton.tonal(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    style: comparisonDeleteStyle(context),
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ),
          ),
        );
        if (confirmed != true) return;
        await _store!.delete(item.id);
      } else {
        final title = await comparisonTitleDialog(
          context,
          previous: item.title,
          count: item.products.length,
        );
        if (title == null) return;
        await _store!.rename(item, title);
      }
      if (mounted) _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update this comparison. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ComparisonTheme(
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(
                'Saved Comparisons',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  letterSpacing: 0,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Revisit your choices. Open, edit or remove a saved comparison.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              TextField(
                decoration: comparisonInput(
                  context,
                  'Search comparisons',
                  search: true,
                ).copyWith(fillColor: colors.surface),
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context, <CompareProduct>[]),
                child: const Text('+ New comparison'),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  for (final count in <int?>[null, 2, 3]) ...[
                    if (count != null) const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        selected: _count == count,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            backgroundColor: _count == count
                                ? colors.secondaryContainer
                                : colors.surface,
                            side: BorderSide(
                              color: _count == count
                                  ? colors.secondaryContainer
                                  : colors.outline,
                            ),
                          ),
                          onPressed: () => setState(() => _count = count),
                          child: Text(
                            count == null ? 'All' : '$count products',
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 28),
              FutureBuilder<List<SavedProductComparison>>(
                future: _records,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        const Text('Could not load your saved comparisons.'),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Try again'),
                        ),
                      ],
                    );
                  }
                  final records = snapshot.requireData;
                  final visible = records.where(
                    (r) =>
                        r.title.toLowerCase().contains(_query) &&
                        (_count == null || r.products.length == _count),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (visible.isEmpty)
                        Text(
                          records.isEmpty
                              ? 'No saved comparisons yet. Compare products and tap Save comparison to keep one here.'
                              : 'No matching comparisons.',
                        ),
                      for (final item in visible)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ComparisonCard(
                            radius: 20,
                            padding: 24,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  item.title,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colors.primary,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '${item.products.length} products',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                for (final product in item.products)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 20,
                                      left: 4,
                                      right: 4,
                                    ),
                                    child: ProductIdentity(product, size: 48),
                                  ),
                                const SizedBox(height: 16),
                                FilledButton.tonal(
                                  onPressed: () =>
                                      Navigator.pop(context, item.products),
                                  child: const Text('Open comparison'),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: _busy ? null : () => _edit(item),
                                  child: const Text('Edit'),
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  style: comparisonDeleteStyle(context),
                                  onPressed: _busy
                                      ? null
                                      : () => _edit(item, remove: true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      Text(
                        'Saved comparisons stay on this device.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  );
                },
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
