import 'dart:convert';

import 'package:hef_mobile/models/compare_product.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedProductComparison {
  const SavedProductComparison(this.id, this.title, this.products);
  final String id;
  final String title;
  final List<CompareProduct> products;
}

class ComparisonStore {
  ComparisonStore(String server, String account)
    : _prefix =
          'hef.comparisons.${Uri.encodeComponent(server)}/${Uri.encodeComponent(account)}/';
  final String _prefix;
  final _preferences = SharedPreferencesAsync();

  Future<List<SavedProductComparison>> all() async {
    final keys =
        (await _preferences.getKeys())
            .where(
              (k) => k.startsWith(_prefix) && k != '${_prefix}example-hidden',
            )
            .toList()
          ..sort((a, b) => b.compareTo(a));
    final records = <SavedProductComparison>[];
    for (final key in keys) {
      final value = await _preferences.getString(key);
      if (value == null) continue;
      final data = jsonDecode(value) as Map<String, dynamic>;
      // Older previews could save sample products alongside catalog entries.
      final products = (data['products'] as List)
          .map((v) => CompareProduct.fromJson(v as Map<String, dynamic>))
          .where(
            (p) => !const {
              'example-oat',
              'example-soy',
              'example-almond',
            }.contains(p.barcode),
          )
          .toList();
      if (products.length < 2) continue;
      records.add(
        SavedProductComparison(
          key.substring(_prefix.length),
          data['title'] as String,
          products,
        ),
      );
    }
    return records;
  }

  Future<void> save(String title, List<CompareProduct> products) {
    final id = DateTime.now().toUtc().microsecondsSinceEpoch.toString();
    return _write(id, title, products);
  }

  Future<void> rename(SavedProductComparison item, String title) =>
      _write(item.id, title, item.products);
  Future<void> _write(String id, String title, List<CompareProduct> products) {
    return _preferences.setString(
      '$_prefix$id',
      jsonEncode({
        'title': title,
        'products': products.map((p) => p.toJson()).toList(),
      }),
    );
  }

  Future<void> delete(String id) async {
    await _preferences.remove('$_prefix$id');
  }
}
