class IngredientCategories {
  const IngredientCategories._();

  static const List<String> all = [
    'Vegetables',
    'Fruits',
    'Dairy & Eggs',
    'Protein',
    'Carbohydrates',
    'Drinks',
    'Condiments',
    'Snacks',
  ];
}

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

String formatDisplayDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// YYYY-MM-DD
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

/// Parses `YYYY-MM-DD` into a local date.
DateTime parseApiDate(String value) {
  final parts = value.split('T').first.split('-');
  if (parts.length != 3) {
    throw FormatException('Invalid date: $value');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.expirationDate,
    this.imageUrl,
    this.createdAt,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'] as String?;
    return Ingredient(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      category: json['category'] as String,
      quantity: (json['quantity'] as String?) ?? '',
      expirationDate: parseApiDate(json['expiration_date'] as String),
      imageUrl: json['image'] as String?,
      createdAt: created == null ? null : DateTime.parse(created),
    );
  }

  final int id;
  final String name;
  final String category;
  final String quantity;
  final DateTime expirationDate;
  final String? imageUrl;
  final DateTime? createdAt;

  String get displayQuantity => quantity.trim().isEmpty ? '-' : quantity;

  int daysUntilExpiry({DateTime? today}) {
    final now = today ?? DateTime.now();
    final from = DateTime.utc(now.year, now.month, now.day);
    final to = DateTime.utc(
      expirationDate.year,
      expirationDate.month,
      expirationDate.day,
    );
    return to.difference(from).inDays;
  }

  String expiryLabel({DateTime? today}) {
    final days = daysUntilExpiry(today: today);
    if (days < -1) return 'Expired: ${-days} days ago';
    if (days == -1) return 'Expired: yesterday';
    if (days == 0) return 'Expires: today';
    if (days == 1) return 'Expires: tomorrow';
    if (days <= 7) return 'Expires: in $days days';
    final d = expirationDate;
    return 'Expires: ${d.day} ${_monthNames[d.month - 1]} ${d.year}';
  }

  bool isExpired({DateTime? today}) => daysUntilExpiry(today: today) < 0;
}

class IngredientInput {
  const IngredientInput({
    required this.name,
    required this.category,
    required this.quantity,
    required this.expirationDate,
  });

  final String name;
  final String category;
  final String quantity;
  final DateTime expirationDate;

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'quantity': quantity,
    'expiration_date': formatApiDate(expirationDate),
  };
}
