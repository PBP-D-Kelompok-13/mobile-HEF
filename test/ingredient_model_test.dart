import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';

Ingredient _ingredient({String quantity = '2 pcs', DateTime? expirationDate}) {
  return Ingredient(
    id: 1,
    name: 'Milk',
    category: 'Dairy & Eggs',
    quantity: quantity,
    expirationDate: expirationDate ?? DateTime(2027, 1, 15),
  );
}

void main() {
  final today = DateTime(2026, 12, 7, 15, 30);

  group('Ingredient.fromJson', () {
    test('parses all fields', () {
      final ingredient = Ingredient.fromJson({
        'id': 7,
        'name': 'Lettuce',
        'category': 'Vegetables',
        'quantity': '1',
        'expiration_date': '2027-03-04',
        'image': 'https://example.com/lettuce.png',
        'created_at': '2026-12-01T10:00:00Z',
      });

      expect(ingredient.id, 7);
      expect(ingredient.name, 'Lettuce');
      expect(ingredient.category, 'Vegetables');
      expect(ingredient.quantity, '1');
      expect(ingredient.expirationDate, DateTime(2027, 3, 4));
      expect(ingredient.imageUrl, 'https://example.com/lettuce.png');
      expect(ingredient.createdAt, isNotNull);
    });

    test('handles missing image and created_at', () {
      final ingredient = Ingredient.fromJson({
        'id': 1,
        'name': 'Rice',
        'category': 'Carbohydrates',
        'quantity': null,
        'expiration_date': '2027-01-15',
      });

      expect(ingredient.imageUrl, isNull);
      expect(ingredient.createdAt, isNull);
      expect(ingredient.quantity, '');
    });
  });

  group('days until expiry', () {
    test('counts calendar days and ignores time of day', () {
      expect(
        _ingredient(expirationDate: DateTime(2026, 12, 12))
            .daysUntilExpiry(today: today),
        5,
      );
      expect(
        _ingredient(expirationDate: DateTime(2026, 12, 7))
            .daysUntilExpiry(today: today),
        0,
      );
      expect(
        _ingredient(expirationDate: DateTime(2026, 12, 5))
            .daysUntilExpiry(today: today),
        -2,
      );
    });
  });

  group('expiryLabel', () {
    String label(DateTime date) =>
        _ingredient(expirationDate: date).expiryLabel(today: today);

    test('relative label within a week', () {
      expect(label(DateTime(2026, 12, 12)), 'Expires: in 5 days');
      expect(label(DateTime(2026, 12, 14)), 'Expires: in 7 days');
      expect(label(DateTime(2026, 12, 8)), 'Expires: tomorrow');
      expect(label(DateTime(2026, 12, 7)), 'Expires: today');
    });

    test('absolute date beyond a week', () {
      expect(label(DateTime(2027, 1, 15)), 'Expires: 15 Jan 2027');
    });

    test('expired labels', () {
      expect(label(DateTime(2026, 12, 6)), 'Expired: yesterday');
      expect(label(DateTime(2026, 12, 4)), 'Expired: 3 days ago');
      expect(
        _ingredient(expirationDate: DateTime(2026, 12, 4))
            .isExpired(today: today),
        isTrue,
      );
    });
  });

  test('displayQuantity falls back to a dash', () {
    expect(_ingredient(quantity: '').displayQuantity, '-');
    expect(_ingredient(quantity: '  ').displayQuantity, '-');
    expect(_ingredient(quantity: '3 kg').displayQuantity, '3 kg');
  });

  test('IngredientInput.toJson uses API field names and date format', () {
    final json = IngredientInput(
      name: 'Milk',
      category: 'Dairy & Eggs',
      quantity: '1 pcs',
      expirationDate: DateTime(2027, 4, 3),
    ).toJson();

    expect(json, {
      'name': 'Milk',
      'category': 'Dairy & Eggs',
      'quantity': '1 pcs',
      'expiration_date': '2027-04-03',
    });
  });

  test('date formatting', () {
    expect(formatDisplayDate(DateTime(2027, 4, 3)), '03/04/2027');
    expect(formatApiDate(DateTime(2027, 4, 3)), '2027-04-03');
    expect(parseApiDate('2027-04-03T00:00:00Z'), DateTime(2027, 4, 3));
    expect(() => parseApiDate('nope'), throwsFormatException);
  });
}
