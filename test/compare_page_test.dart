import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/pages/compare_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/comparison_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  const names = ['Cereal', 'Coffee', 'Rice'];
  final catalog = [
    for (final (index, name) in names.indexed)
      {
        'barcode': '00$index',
        'name': name,
        'brand': 'Farm',
        'nutri_grade': index == 1 ? null : ' b ',
        'eco_grade': index == 2 ? 'unknown' : 'a',
      },
  ];

  Map<String, dynamic> catalogResponse(http.Request request) {
    if (request.url.path == '/api/v1/comparisons/') {
      final codes = request.url.queryParametersAll['barcode']!;
      return {
        'results': [
          for (final code in codes)
            catalog.singleWhere((p) => p['barcode'] == code),
        ],
      };
    }
    expect(request.url.path, '/api/products/');
    return {'results': catalog};
  }

  Future<void> pumpPage(WidgetTester tester, MockClient client) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2500);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiClient(client: client);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: api),
          ChangeNotifierProvider(
            create: (_) => AuthState(api, initialToken: 'example'),
          ),
        ],
        child: MaterialApp(
          home: const Scaffold(body: Text('Home')),
          initialRoute: '/compare',
          routes: {'/compare': (_) => const ComparePage()},
        ),
      ),
    );
  }

  testWidgets(
    'compares two or three distinct products and resets scores after removal',
    (tester) async {
      await pumpPage(
        tester,
        MockClient(
          (request) async =>
              http.Response(jsonEncode(catalogResponse(request)), 200),
        ),
      );
      Future<void> openPicker() async {
        await tester.tap(find.text('Add product').first);
        await tester.pumpAndSettle();
      }

      Future<void> choose(String name) async {
        await tester.tap(find.text('Select $name'));
        await tester.pumpAndSettle();
      }

      expect(find.text('0 of 3 products'), findsOneWidget);
      final compare = find.widgetWithText(FilledButton, 'Compare products');
      expect(tester.widget<FilledButton>(compare).onPressed, isNull);
      await openPicker();
      await choose('Cereal');
      expect(tester.widget<FilledButton>(compare).onPressed, isNull);
      await openPicker();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Select Cereal'),
            )
            .onPressed,
        isNull,
      );
      await choose('Coffee');
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(find.text('Scores at a glance'), findsOneWidget);
      expect(find.text('Eco-Score'), findsWidgets);
      expect(find.text('B'), findsOneWidget);
      expect(find.text('Not available'), findsOneWidget);
      await openPicker();
      await choose('Rice');
      expect(find.text('Add product'), findsNothing);
      expect(find.text('Replace'), findsNWidgets(3));
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(find.text('Grade provided'), findsNWidgets(4));
      await tester.tap(find.byTooltip('Remove Coffee'));
      await tester.pumpAndSettle();
      expect(find.text('Scores at a glance'), findsNothing);
      expect(tester.widget<FilledButton>(compare).onPressed, isNotNull);
    },
  );

  testWidgets(
    'requests the Django catalog, retries failures and searches by barcode',
    (tester) async {
      final requests = <Uri>[];
      await pumpPage(
        tester,
        MockClient((request) async {
          requests.add(request.url);
          if (requests.length == 1) return http.Response('Not available', 503);
          final query = request.url.queryParameters['q'];
          return http.Response(
            jsonEncode({
              'results': query == '002' ? [catalog.last] : [],
            }),
            200,
          );
        }),
      );
      await tester.tap(find.text('Add product').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No products found.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '002');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(requests.last.path, '/api/products/');
      expect(requests.last.queryParameters['q'], '002');
      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Coffee'), findsNothing);
    },
  );

  testWidgets('saves a named comparison, reopens, renames and deletes it', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await pumpPage(
      tester,
      MockClient((request) async {
        final response = request.url.path == '/api/v1/user/'
            ? {
                'id': 2,
                'username': 'student',
                'email': 'demo@example.test',
                'date_of_birth': '2000-01-01',
              }
            : catalogResponse(request);
        return http.Response(jsonEncode(response), 200);
      }),
    );
    Future<void> tap(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Add product');
    await tap('Select Cereal');
    await tap('Add product');
    await tap('Select Coffee');
    await tap('Compare products');
    await tap('Save comparison');
    await tester.enterText(find.byType(TextFormField), 'Breakfast');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save comparison').last);
    await tester.pumpAndSettle();
    await tap('Saved comparisons');
    expect(find.text('Breakfast'), findsOneWidget);
    await tap('Open comparison');
    expect(find.text('Scores at a glance'), findsOneWidget);
    await tap('Saved comparisons');
    await tap('Edit');
    await tester.enterText(find.byType(TextFormField), 'Pantry');
    await tester.pumpAndSettle();
    await tap('Save changes');
    expect(find.text('Pantry'), findsOneWidget);
    expect(await ComparisonStore('http://10.0.2.2:8000', '3').all(), isEmpty);
    await tap('Delete');
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('Delete')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No saved comparisons yet'), findsOneWidget);
  });
  testWidgets('back navigation, filters and new comparison on a phone', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await pumpPage(
      tester,
      MockClient(
        (req) async => http.Response(
          jsonEncode({
            'id': 4,
            'username': 'student',
            'email': 'test@example.test',
            'date_of_birth': '2000-01-01',
          }),
          200,
        ),
      ),
    );
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved comparisons'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Compare Products'), findsOneWidget);
    await tester.tap(find.text('Saved comparisons'));
    await tester.pumpAndSettle();
    expect(find.text('Plant-based milk options'), findsNothing);
    await tester.tap(find.text('3 products'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No saved comparisons yet'), findsOneWidget);
    await tester.tap(find.text('+ New comparison'));
    await tester.pumpAndSettle();
    expect(find.text('Example data · for wireframing'), findsNothing);
    expect(find.text('Choose a product'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
