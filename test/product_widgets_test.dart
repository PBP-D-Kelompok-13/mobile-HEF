import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/widgets/product_card.dart';
import 'package:hef_mobile/widgets/product_score_widgets.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('Score widgets', () {
    testWidgets('ScoreBadge renders grade letter or fallback question mark', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const Row(
            children: [
              ScoreBadge(label: 'Eco', grade: 'a'),
              ScoreBadge(label: 'Nutri', grade: ''),
            ],
          ),
        ),
      );

      expect(find.text('Eco A'), findsOneWidget);
      expect(find.text('Nutri ?'), findsOneWidget);
    });

    testWidgets('ScoreScaleBar renders A through E grades and summary', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ScoreScaleBar(
            title: 'Eco-Score',
            grade: 'b',
            summary: 'Low environmental impact',
          ),
        ),
      );

      expect(find.text('Eco-Score'), findsOneWidget);
      expect(find.text('Low environmental impact'), findsOneWidget);
      for (final letter in ['A', 'B', 'C', 'D', 'E']) {
        expect(find.text(letter), findsWidgets);
      }
    });

    testWidgets('OpenFoodFactsAttribution shows ODbL credit', (tester) async {
      await tester.pumpWidget(wrap(const OpenFoodFactsAttribution()));
      expect(find.textContaining('Open Food Facts'), findsOneWidget);
      expect(find.textContaining('ODbL'), findsOneWidget);
    });
  });

  group('ProductCard', () {
    testWidgets('displays product info and fires tap and bookmark callbacks', (
      tester,
    ) async {
      var tapped = false;
      var bookmarked = false;
      const product = Product(
        barcode: '3017620422003',
        name: 'Oat Milk Organic',
        brand: 'GreenFields',
        category: 'Beverages',
        quantity: '1 L',
        ecoGrade: 'a',
        nutriGrade: 'b',
        isSaved: false,
      );

      await tester.pumpWidget(
        wrap(
          ProductCard(
            product: product,
            onTap: () => tapped = true,
            onToggleBookmark: () => bookmarked = true,
          ),
        ),
      );

      expect(find.text('Oat Milk Organic'), findsOneWidget);
      expect(find.textContaining('GreenFields'), findsOneWidget);
      expect(find.text('Beverages'), findsOneWidget);
      expect(find.text('Eco A'), findsOneWidget);
      expect(find.text('Nutri B'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border), findsOneWidget);

      await tester.tap(find.byKey(const Key('bookmark_3017620422003')));
      expect(bookmarked, isTrue);

      await tester.tap(find.text('Oat Milk Organic'));
      expect(tapped, isTrue);
    });

    testWidgets('shows filled bookmark icon when saved', (tester) async {
      const product = Product(
        barcode: '3017620422003',
        name: 'Saved Oat Milk',
        isSaved: true,
      );

      await tester.pumpWidget(
        wrap(
          ProductCard(
            product: product,
            onTap: () {},
            onToggleBookmark: () {},
          ),
        ),
      );

      expect(find.byIcon(Icons.bookmark), findsOneWidget);
    });
  });
}
