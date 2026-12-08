class CompareProduct {
  const CompareProduct({
    required this.barcode,
    required this.name,
    required this.brand,
    this.quantity = '',
    this.imageUrl = '',
    this.nutriGrade,
    this.ecoGrade,
  });

  final String barcode;
  final String name;
  final String brand;
  final String imageUrl;
  final String quantity;
  String get details =>
      [brand, quantity].where((s) => s.isNotEmpty).join(' · ');
  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'quantity': quantity,
    'image_url': imageUrl,
    'eco_grade': ecoGrade,
    'nutri_grade': nutriGrade,
  };
  final String? nutriGrade;
  final String? ecoGrade;

  String get description => [if (brand.isNotEmpty) brand, barcode].join(' · ');

  factory CompareProduct.fromJson(Map<String, dynamic> json) {
    final barcode = json['barcode'] as String;
    final name = (json['name'] as String? ?? '').trim();
    return CompareProduct(
      barcode: barcode,
      name: name.isEmpty ? barcode : name,
      brand: (json['brand'] as String? ?? '').trim(),
      quantity: (json['quantity'] as String? ?? '').trim(),
      imageUrl: (json['image_url'] as String? ?? '').trim(),
      nutriGrade: _grade(json['nutri_grade']),
      ecoGrade: _grade(json['eco_grade']),
    );
  }

  static String? _grade(Object? value) {
    final grade = value is String ? value.trim().toUpperCase() : '';
    return const {'A', 'B', 'C', 'D', 'E'}.contains(grade) ? grade : null;
  }
}
