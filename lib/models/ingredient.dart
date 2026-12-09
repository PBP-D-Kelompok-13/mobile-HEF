import 'dart:typed_data';

/// Mirrors the Django `Ingredient` model of the website version.
class IngredientCategories {
  const IngredientCategories._();

  /// Same values as `Ingredient.CATEGORY_CHOICES` in Django.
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

/// DD/MM/YYYY, as shown in the forms.
String formatDisplayDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// YYYY-MM-DD, as Django's DateField expects.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

/// Parses `YYYY-MM-DD` (a trailing time part is ignored) into a local date.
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

  /// Quantity text for the UI; "-" when empty.
  String get displayQuantity => quantity.trim().isEmpty ? '-' : quantity;

  /// Same as Django's `days_until_expiry` (negative when already expired).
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

  /// Label for the expiry chip, e.g. "Expires: in 5 days".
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

/// An image chosen by the user, ready to upload.
class IngredientPhoto {
  const IngredientPhoto({
    required this.bytes,
    required this.fileName,
    required this.subtype,
  });

  final Uint8List bytes;
  final String fileName;

  /// MIME subtype, e.g. "jpeg" or "png" (sent as `image/<subtype>`).
  final String subtype;

  /// Works out the MIME subtype from a MIME type or, failing that, the file
  /// extension. Defaults to "jpeg".
  static String subtypeFor(String fileName, [String? mimeType]) {
    String normalize(String value) {
      final lower = value.toLowerCase();
      return lower == 'jpg' ? 'jpeg' : lower;
    }

    if (mimeType != null && mimeType.startsWith('image/')) {
      return normalize(mimeType.substring('image/'.length));
    }
    final dot = fileName.lastIndexOf('.');
    if (dot != -1 && dot < fileName.length - 1) {
      return normalize(fileName.substring(dot + 1));
    }
    return 'jpeg';
  }
}

/// Writable fields, sent on create and update.
class IngredientInput {
  const IngredientInput({
    required this.name,
    required this.category,
    required this.quantity,
    required this.expirationDate,
    this.photo,
    this.removePhoto = false,
  });

  final String name;
  final String category;
  final String quantity;
  final DateTime expirationDate;

  /// New image to upload. When set, the request is sent as multipart.
  final IngredientPhoto? photo;

  /// Clear the existing image (ignored when [photo] is set).
  final bool removePhoto;

  Map<String, String> toFields() => {
    'name': name,
    'category': category,
    'quantity': quantity,
    'expiration_date': formatApiDate(expirationDate),
  };

  /// JSON body for requests without a new photo.
  Map<String, dynamic> toJson() => {
    ...toFields(),
    if (photo == null && removePhoto) 'image': null,
  };
}

/// "Oct 25, 2026" - used in compact lists such as the profile page.
String formatShortDate(DateTime date) =>
    '${_monthNames[date.month - 1]} ${_two(date.day)}, ${date.year}';

/// The [limit] ingredients that expire first, nearest date first.
/// Ties are broken by name, then id, so the order is stable.
List<Ingredient> soonestExpiring(
  Iterable<Ingredient> ingredients, {
  int limit = 3,
}) {
  final sorted = ingredients.toList()
    ..sort((a, b) {
      final byDate = a.expirationDate.compareTo(b.expirationDate);
      if (byDate != 0) return byDate;
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (byName != 0) return byName;
      return a.id.compareTo(b.id);
    });
  return sorted.take(limit).toList();
}
