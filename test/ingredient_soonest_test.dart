import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';

Ingredient _item(int id, String name, DateTime date) => Ingredient(
  id: id,
  name: name,
  category: 'Vegetables',
  quantity: '1',
  expirationDate: date,
);

void main() {
  group('soonestExpiring', () {
    test('sorts ascending by expiration date and keeps the top 3', () {
      final result = soonestExpiring([
        _item(1, 'Rice', DateTime(2027, 1, 15)),
        _item(2, 'Lettuce', DateTime(2026, 12, 12)),
        _item(3, 'Milk', DateTime(2026, 12, 14)),
        _item(4, 'Pasta', DateTime(2027, 6, 1)),
        _item(5, 'Eggs', DateTime(2026, 12, 13)),
      ]);

      expect(result.map((i) => i.name), ['Lettuce', 'Eggs', 'Milk']);
    });

    test('returns everything when there are fewer than the limit', () {
      final result = soonestExpiring([
        _item(1, 'Rice', DateTime(2027, 1, 15)),
        _item(2, 'Milk', DateTime(2026, 12, 14)),
      ]);

      expect(result.map((i) => i.name), ['Milk', 'Rice']);
    });

    test('returns an empty list for no ingredients', () {
      expect(soonestExpiring(const []), isEmpty);
    });

    test('breaks ties by name, then id', () {
      final date = DateTime(2026, 12, 12);
      final result = soonestExpiring([
        _item(3, 'tomato', date),
        _item(2, 'Apple', date),
        _item(1, 'apple', date),
      ]);

      expect(result.map((i) => i.id), [1, 2, 3]);
    });

    test('respects a custom limit and does not mutate the input', () {
      final input = [
        _item(1, 'Rice', DateTime(2027, 1, 15)),
        _item(2, 'Milk', DateTime(2026, 12, 14)),
      ];

      final result = soonestExpiring(input, limit: 1);

      expect(result.single.name, 'Milk');
      expect(input.first.name, 'Rice');
    });
  });

  test('formatShortDate zero-pads the day', () {
    expect(formatShortDate(DateTime(2026, 10, 25)), 'Oct 25, 2026');
    expect(formatShortDate(DateTime(2026, 11, 2)), 'Nov 02, 2026');
  });
}
