import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';

void main() {
  group('Product.fromJson', () {
    test('parses flat DRF fields and computed properties', () {
      final product = Product.fromJson({
        'barcode': '3017620422003',
        'name': 'Oat Milk Organic',
        'brand': 'GreenFields',
        'category': 'Beverages',
        'quantity': '1 L',
        'description': 'Plant-based oat drink',
        'image_url': 'https://example.com/oat.jpg',
        'labels': 'Organic, Vegan, Gluten-free, Extra',
        'eco_grade': 'A',
        'nutri_grade': 'b',
        'nova_group': 2,
        'sugars_100g': 4.2,
        'sugars_level': 'low',
        'salt_100g': 0.1,
        'salt_level': 'low',
        'fat_100g': 1.5,
        'fat_level': 'moderate',
        'calories_100g': 46,
        'kj_100g': 193,
        'fiber_100g': 0.8,
        'co2_kg': 0.9,
        'co2_agriculture': 0.5,
        'co2_processing': 0.2,
        'co2_packaging': 0.15,
        'co2_transport': 0.15,
        'origin': 'Sweden',
        'packaging': 'Carton',
        'ingredients': 'Water, oats 10%, sea salt',
        'allergens': 'Oats',
        'is_saved': true,
        'can_manage': true,
      });

      expect(product.barcode, '3017620422003');
      expect(product.name, 'Oat Milk Organic');
      expect(product.brand, 'GreenFields');
      expect(product.category, 'Beverages');
      expect(product.ecoGrade, 'a');
      expect(product.nutriGrade, 'b');
      expect(product.novaGroup, 2);
      expect(product.labels, ['Organic', 'Vegan', 'Gluten-free']);
      expect(product.ecoSummary, 'Very low environmental impact');
      expect(product.nutriSummary, 'Good nutritional quality');
      expect(product.novaLabel, 'Group 2 - Processed culinary ingredients');
      expect(product.sugars100g, 4.2);
      expect(product.sugarsLevel, 'low');
      expect(product.calories100g, 46.0);
      expect(product.isSaved, isTrue);
      expect(product.canManage, isTrue);
      expect(product.co2Parts.length, 3);
      expect(product.co2Parts[0].label, 'Growing');
      expect(product.co2Parts[0].pct, 50.0);
      expect(product.co2Parts[2].label, 'Packaging & transport');
      expect(product.co2Parts[2].pct, 30.0);
    });

    test(
      'parses nested nutrition_per_100g and handles unknown/null grades',
      () {
        final product = Product.fromJson({
          'barcode': '12345678',
          'name': 'Plain Snack',
          'eco_grade': 'unknown',
          'nutri_grade': null,
          'nutrition_per_100g': {
            'sugars': 12.5,
            'salt': 0.8,
            'fat': 8.0,
            'calories': 210,
            'fiber': 3.2,
          },
        });

        expect(product.ecoGrade, '');
        expect(product.nutriGrade, '');
        expect(product.ecoSummary, 'Eco-Score not available');
        expect(product.nutriSummary, 'Nutri-Score not available');
        expect(product.novaLabel, 'Not classified');
        expect(product.sugars100g, 12.5);
        expect(product.salt100g, 0.8);
        expect(product.fat100g, 8.0);
        expect(product.calories100g, 210.0);
        expect(product.fiber100g, 3.2);
        expect(product.co2Parts, isEmpty);
        expect(product.isSaved, isFalse);
        expect(product.canManage, isFalse);
      },
    );

    test('uses precomputed co2_parts when provided by API', () {
      final product = Product.fromJson({
        'barcode': '12345678',
        'name': 'Coffee Beans',
        'co2_parts': [
          {'label': 'Growing', 'value': 1.2, 'pct': 60.0, 'tone': 'forest'},
          {'label': 'Production', 'value': 0.8, 'pct': 40.0, 'tone': 'citrus'},
        ],
      });

      expect(product.co2Parts.length, 2);
      expect(product.co2Parts[0].label, 'Growing');
      expect(product.co2Parts[0].tone, 'forest');
      expect(product.co2Parts[1].value, 0.8);
    });
  });

  group('ProductPage.fromJson', () {
    test('parses paginated DRF response', () {
      final page = ProductPage.fromJson({
        'count': 2,
        'next': 'http://localhost:8000/api/v1/products/?page=2',
        'results': [
          {'barcode': '12345678', 'name': 'Item 1'},
          {'barcode': '87654321', 'name': 'Item 2'},
        ],
      });

      expect(page.count, 2);
      expect(page.hasNext, isTrue);
      expect(page.results.map((p) => p.barcode), ['12345678', '87654321']);
    });
  });

  group('ProductInput and barcode validation', () {
    test('validates 8 to 14 digit barcodes', () {
      expect(isValidBarcode('3017620422003'), isTrue);
      expect(isValidBarcode('12345678'), isTrue);
      expect(isValidBarcode('1234567'), isFalse);
      expect(isValidBarcode('123456789012345'), isFalse);
      expect(isValidBarcode('1234abcd'), isFalse);
    });

    test('serializes ProductInput with and without barcode', () {
      const input = ProductInput(
        barcode: '2000000099999',
        name: 'Home Granola',
        brand: 'Local',
        category: 'Breakfast',
        ecoGrade: 'b',
        nutriGrade: 'a',
        novaGroup: 1,
        calories100g: 380,
      );

      final createJson = input.toJson();
      expect(createJson['barcode'], '2000000099999');
      expect(createJson['name'], 'Home Granola');
      expect(createJson['category'], 'Breakfast');
      expect(createJson['eco_grade'], 'b');
      expect(createJson['nutri_grade'], 'a');
      expect(createJson['nova_group'], 1);
      expect(createJson['calories_100g'], 380);

      final editJson = input.toJson(includeBarcode: false);
      expect(editJson.containsKey('barcode'), isFalse);
    });
  });
}
