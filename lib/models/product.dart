class ProductCategories {
  const ProductCategories._();

  static const List<String> all = [
    'Beverages',
    'Snacks',
    'Breakfast',
    'Pantry staples',
    'Other',
  ];
}

class ProductGrades {
  const ProductGrades._();

  static const List<String> all = ['a', 'b', 'c', 'd', 'e'];
}

class ProductLevels {
  const ProductLevels._();

  static const List<String> all = ['low', 'moderate', 'high'];
}

bool isValidBarcode(String value) {
  final code = value.trim();
  if (code.length < 8 || code.length > 14) return false;
  return RegExp(r'^\d+$').hasMatch(code);
}

class Co2Part {
  const Co2Part({
    required this.label,
    required this.value,
    required this.pct,
    required this.tone,
  });

  factory Co2Part.fromJson(Map<String, dynamic> json) {
    return Co2Part(
      label: (json['label'] as String?) ?? '',
      value: (json['value'] as num?)?.toDouble() ?? 0,
      pct: (json['pct'] as num?)?.toDouble() ?? 0,
      tone: (json['tone'] as String?) ?? 'forest',
    );
  }

  final String label;
  final double value;
  final double pct;
  final String tone;
}

class Product {
  const Product({
    required this.barcode,
    required this.name,
    this.brand = '',
    this.category = 'Other',
    this.quantity = '',
    this.description = '',
    this.imageUrl = '',
    this.labels = const [],
    this.ecoGrade = '',
    this.nutriGrade = '',
    this.novaGroup,
    this.sugars100g,
    this.sugarsLevel = '',
    this.salt100g,
    this.saltLevel = '',
    this.fat100g,
    this.fatLevel = '',
    this.calories100g,
    this.kj100g,
    this.fiber100g,
    this.co2Kg,
    this.co2Agriculture,
    this.co2Processing,
    this.co2Packaging,
    this.co2Transport,
    this.precomputedCo2Parts,
    this.origin = '',
    this.packaging = '',
    this.ingredients = '',
    this.allergens = '',
    this.isSaved = false,
    this.canManage = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final nutrition = json['nutrition_per_100g'] as Map<String, dynamic>?;
    final rawParts = json['co2_parts'] as List<dynamic>?;
    return Product(
      barcode: (json['barcode'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      category: _cleanCategory(json['category'] as String?),
      quantity: (json['quantity'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      imageUrl: (json['image_url'] as String?) ?? '',
      labels: _parseLabels(json['label_list'] ?? json['labels']),
      ecoGrade: _cleanGrade(json['eco_grade'] as String?),
      nutriGrade: _cleanGrade(json['nutri_grade'] as String?),
      novaGroup: (json['nova_group'] as num?)?.toInt(),
      sugars100g: _parseDouble(json['sugars_100g'] ?? nutrition?['sugars']),
      sugarsLevel: _cleanLevel(json['sugars_level'] as String?),
      salt100g: _parseDouble(json['salt_100g'] ?? nutrition?['salt']),
      saltLevel: _cleanLevel(json['salt_level'] as String?),
      fat100g: _parseDouble(json['fat_100g'] ?? nutrition?['fat']),
      fatLevel: _cleanLevel(json['fat_level'] as String?),
      calories100g: _parseDouble(
        json['calories_100g'] ?? nutrition?['calories'],
      ),
      kj100g: _parseDouble(json['kj_100g']),
      fiber100g: _parseDouble(json['fiber_100g'] ?? nutrition?['fiber']),
      co2Kg: _parseDouble(json['co2_kg']),
      co2Agriculture: _parseDouble(json['co2_agriculture']),
      co2Processing: _parseDouble(json['co2_processing']),
      co2Packaging: _parseDouble(json['co2_packaging']),
      co2Transport: _parseDouble(json['co2_transport']),
      precomputedCo2Parts: rawParts
          ?.whereType<Map<String, dynamic>>()
          .map(Co2Part.fromJson)
          .toList(),
      origin: (json['origin'] as String?) ?? '',
      packaging: (json['packaging'] as String?) ?? '',
      ingredients: (json['ingredients'] as String?) ?? '',
      allergens: (json['allergens'] as String?) ?? '',
      isSaved: (json['is_saved'] as bool?) ?? false,
      canManage: (json['can_manage'] as bool?) ?? false,
    );
  }

  static const Map<String, String> _ecoSummaries = {
    'a': 'Very low environmental impact',
    'b': 'Low environmental impact',
    'c': 'Moderate environmental impact',
    'd': 'High environmental impact',
    'e': 'Very high environmental impact',
  };

  static const Map<String, String> _nutriSummaries = {
    'a': 'Strong nutritional quality',
    'b': 'Good nutritional quality',
    'c': 'Balanced — enjoy mindfully',
    'd': 'Lower nutritional quality',
    'e': 'Limit — high in calories, sugar, or fat',
  };

  static const Map<int, String> _novaLabels = {
    1: 'Group 1 - Unprocessed or minimally processed',
    2: 'Group 2 - Processed culinary ingredients',
    3: 'Group 3 - Processed foods',
    4: 'Group 4 - Ultra-processed foods',
  };

  final String barcode;
  final String name;
  final String brand;
  final String category;
  final String quantity;
  final String description;
  final String imageUrl;
  final List<String> labels;
  final String ecoGrade;
  final String nutriGrade;
  final int? novaGroup;
  final double? sugars100g;
  final String sugarsLevel;
  final double? salt100g;
  final String saltLevel;
  final double? fat100g;
  final String fatLevel;
  final double? calories100g;
  final double? kj100g;
  final double? fiber100g;
  final double? co2Kg;
  final double? co2Agriculture;
  final double? co2Processing;
  final double? co2Packaging;
  final double? co2Transport;
  final List<Co2Part>? precomputedCo2Parts;
  final String origin;
  final String packaging;
  final String ingredients;
  final String allergens;
  final bool isSaved;
  final bool canManage;

  String get ecoSummary =>
      _ecoSummaries[ecoGrade] ?? 'Eco-Score not available';

  String get nutriSummary =>
      _nutriSummaries[nutriGrade] ?? 'Nutri-Score not available';

  String get novaLabel => _novaLabels[novaGroup] ?? 'Not classified';

  List<Co2Part> get co2Parts {
    if (precomputedCo2Parts != null) return precomputedCo2Parts!;
    final raw = <(String, double, String)>[
      ('Growing', co2Agriculture ?? 0, 'forest'),
      ('Production', co2Processing ?? 0, 'citrus'),
      (
        'Packaging & transport',
        (co2Packaging ?? 0) + (co2Transport ?? 0),
        'watermelon',
      ),
    ];
    final total = raw.fold<double>(0, (sum, item) => sum + item.$2);
    if (total <= 0) return const [];
    return [
      for (final (label, val, tone) in raw)
        if (val > 0)
          Co2Part(
            label: label,
            value: _round(val, 2),
            pct: _round(val / total * 100, 1),
            tone: tone,
          ),
    ];
  }

  Product copyWith({bool? isSaved, bool? canManage}) {
    return Product(
      barcode: barcode,
      name: name,
      brand: brand,
      category: category,
      quantity: quantity,
      description: description,
      imageUrl: imageUrl,
      labels: labels,
      ecoGrade: ecoGrade,
      nutriGrade: nutriGrade,
      novaGroup: novaGroup,
      sugars100g: sugars100g,
      sugarsLevel: sugarsLevel,
      salt100g: salt100g,
      saltLevel: saltLevel,
      fat100g: fat100g,
      fatLevel: fatLevel,
      calories100g: calories100g,
      kj100g: kj100g,
      fiber100g: fiber100g,
      co2Kg: co2Kg,
      co2Agriculture: co2Agriculture,
      co2Processing: co2Processing,
      co2Packaging: co2Packaging,
      co2Transport: co2Transport,
      precomputedCo2Parts: precomputedCo2Parts,
      origin: origin,
      packaging: packaging,
      ingredients: ingredients,
      allergens: allergens,
      isSaved: isSaved ?? this.isSaved,
      canManage: canManage ?? this.canManage,
    );
  }

  static String _cleanCategory(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? 'Other' : trimmed;
  }

  static String _cleanGrade(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    return ProductGrades.all.contains(normalized) ? normalized : '';
  }

  static String _cleanLevel(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    return ProductLevels.all.contains(normalized) ? normalized : '';
  }

  static double? _parseDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static List<String> _parseLabels(Object? value) {
    if (value is List) {
      return value
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .take(3)
          .toList();
    }
    if (value is String) {
      return value
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(3)
          .toList();
    }
    return const [];
  }

  static double _round(double value, int decimals) {
    final factor = decimals == 1 ? 10.0 : 100.0;
    return (value * factor).round() / factor;
  }
}

class ProductPage {
  const ProductPage({
    required this.count,
    required this.results,
    this.hasNext = false,
  });

  factory ProductPage.fromJson(Object? data) {
    if (data is List<dynamic>) {
      final items = data
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
      return ProductPage(count: items.length, results: items);
    }
    if (data is Map<String, dynamic>) {
      final raw = (data['results'] as List<dynamic>?) ?? const [];
      final items = raw
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
      final count = (data['count'] as num?)?.toInt() ?? items.length;
      final hasNext = data['next'] != null || (data['has_next'] == true);
      return ProductPage(count: count, results: items, hasNext: hasNext);
    }
    throw const FormatException('Unexpected product page format');
  }

  final int count;
  final List<Product> results;
  final bool hasNext;
}

class ProductInput {
  const ProductInput({
    required this.barcode,
    required this.name,
    this.brand = '',
    this.category = 'Other',
    this.quantity = '',
    this.description = '',
    this.imageUrl = '',
    this.labels = '',
    this.ecoGrade = '',
    this.nutriGrade = '',
    this.novaGroup,
    this.sugars100g,
    this.sugarsLevel = '',
    this.salt100g,
    this.saltLevel = '',
    this.fat100g,
    this.fatLevel = '',
    this.calories100g,
    this.fiber100g,
    this.co2Kg,
    this.origin = '',
    this.packaging = '',
    this.ingredients = '',
    this.allergens = '',
  });

  final String barcode;
  final String name;
  final String brand;
  final String category;
  final String quantity;
  final String description;
  final String imageUrl;
  final String labels;
  final String ecoGrade;
  final String nutriGrade;
  final int? novaGroup;
  final double? sugars100g;
  final String sugarsLevel;
  final double? salt100g;
  final String saltLevel;
  final double? fat100g;
  final String fatLevel;
  final double? calories100g;
  final double? fiber100g;
  final double? co2Kg;
  final String origin;
  final String packaging;
  final String ingredients;
  final String allergens;

  Map<String, dynamic> toJson({bool includeBarcode = true}) {
    return {
      if (includeBarcode) 'barcode': barcode.trim(),
      'name': name.trim(),
      'brand': brand.trim(),
      'category': category,
      'quantity': quantity.trim(),
      'description': description.trim(),
      'image_url': imageUrl.trim(),
      'labels': labels.trim(),
      'eco_grade': ecoGrade,
      'nutri_grade': nutriGrade,
      'nova_group': novaGroup,
      'sugars_100g': sugars100g,
      'sugars_level': sugarsLevel,
      'salt_100g': salt100g,
      'salt_level': saltLevel,
      'fat_100g': fat100g,
      'fat_level': fatLevel,
      'calories_100g': calories100g,
      'fiber_100g': fiber100g,
      'co2_kg': co2Kg,
      'origin': origin.trim(),
      'packaging': packaging.trim(),
      'ingredients': ingredients.trim(),
      'allergens': allergens.trim(),
    };
  }
}
