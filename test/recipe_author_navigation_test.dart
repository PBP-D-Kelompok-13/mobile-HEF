import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/pages/recipe_discover_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'A saved draft immediately shows nutrition after analysis from either edit entry',
    (tester) async {
      Map<String, Object?>? saved;
      final client = ApiClient(
        client: MockClient((request) async {
          final path = request.url.path;
          final method = request.method;
          if (path == '/api/v1/recipes/discover/') {
            return _response({'count': 0, 'results': []});
          }
          if (path == '/api/v1/recipes/' && method == 'GET') {
            final available = request.url.queryParameters['source'] == 'own'
                ? saved
                : null;
            return _response({
              'count': available == null ? 0 : 1,
              'next': null,
              'results': [?available],
            });
          }
          if (method == 'POST' || method == 'PATCH') {
            final input = jsonDecode(request.body) as Map<String, dynamic>;
            final analyzed = input['action'] == 'analyze';
            saved = {
              ...?saved,
              ...input,
              'id': 11,
              'source': 'own',
              'is_draft': !analyzed,
              'created_at': '2026-12-05T14:00:00+07:00',
              'health_score': analyzed ? 65 : null,
              'nutrition': {
                'nutrients': [
                  if (analyzed)
                    {'name': 'Calories', 'amount': 180, 'unit': 'kcal'},
                ],
              },
            };
            return _response(saved, method == 'POST' ? 201 : 200);
          }
          if (path == '/api/v1/recipes/11/' && method == 'DELETE') {
            saved = null;
            return _response(null, 204);
          }
          if (path == '/api/v1/recipes/11/') return _response(saved);
          return _response({}, 404);
        }),
      );
      final auth = AuthState(client, initialToken: 'session');
      addTearDown(auth.dispose);
      tester.view.physicalSize = const Size(390, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: client),
            ChangeNotifierProvider<AuthState>.value(value: auth),
          ],
          child: MaterialApp(
            theme: lightTheme,
            home: const RecipeDiscoverPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Create'));
      await _type(tester, 'e.g. Roasted Vegetable Quinoa Bowl', 'Carrot soup');
      await _type(tester, 'Search ingredient…', 'Carrot');
      await _type(tester, 'e.g. 100', '100');
      await _tap(tester, find.text('Save as draft'));

      expect(find.text('Carrot soup'), findsOneWidget);
      expect(find.textContaining('Analyze the recipe'), findsOneWidget);
      await _tap(tester, find.text('Back to recipes'));
      expect(find.text('My recipes'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);

      await _tap(tester, find.text('Edit'));
      await _type(
        tester,
        'e.g. Roasted Vegetable Quinoa Bowl',
        'Spiced carrot soup',
      );
      await _tap(tester, find.text('Save as draft'));
      expect(find.text('Spiced carrot soup'), findsOneWidget);
      expect((saved?['ingredient_items'] as List).single['name'], 'Carrot');

      await _tap(tester, find.text('View'));
      await _tap(tester, find.text('Edit recipe'));
      await _tap(tester, find.text('Analyze recipe'));
      expect(find.text('Calories per serving'), findsOneWidget);
      expect(find.textContaining('Analyze the recipe'), findsNothing);
      await _tap(tester, find.text('Back to recipes'));
      expect(find.text('Draft'), findsNothing);

      await _tap(tester, find.text('Edit'));
      await _tap(tester, find.text('Analyze recipe'));
      expect(find.text('Calories per serving'), findsOneWidget);
      expect(find.textContaining('Analyze the recipe'), findsNothing);

      await _tap(tester, find.text('Delete recipe'));
      await _tap(tester, find.text('Cancel'));
      expect(saved, isNotNull);
      await _tap(tester, find.text('Delete recipe'));
      await _tap(tester, find.text('Delete'));
      expect(saved, isNull);
      expect(find.text('You haven’t created a recipe yet.'), findsOneWidget);
    },
  );
}

http.Response _response(Object? body, [int code = 200]) =>
    http.Response(jsonEncode(body), code);

Finder get _vertical => find
    .byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    )
    .first;

Future<void> _tap(WidgetTester tester, Finder target) async {
  if (target.hitTestable().evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target.hitTestable(),
      250,
      scrollable: _vertical,
    );
  }
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String hint, String text) async {
  final input = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.hintText == hint,
  );
  await tester.scrollUntilVisible(
    input.hitTestable().first,
    220,
    scrollable: _vertical,
  );
  await tester.enterText(input.hitTestable().first, text);
  await tester.pumpAndSettle();
}
