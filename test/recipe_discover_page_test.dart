import 'dart:async';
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
  testWidgets('Result and Discover share the current bookmark', (tester) async {
    int? savedId;
    final operations = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        operations.add('${request.method} $path');
        switch (path) {
          case '/api/v1/recipes/discover/':
            return _page('Carrot soup', 3, savedId: savedId);
          case '/api/v1/recipes/spoonacular/3/':
            final response = _page('Carrot soup', 3, savedId: savedId);
            final page = jsonDecode(response.body) as Map<String, dynamic>;
            final summary =
                (page['results'] as List<dynamic>).single
                    as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                ...summary,
                'description': 'A warm carrot and ginger soup.',
                'ingredient_items': [
                  {'name': 'Carrot', 'amount': 200, 'unit': 'g'},
                ],
                'instruction_steps': ['Simmer.'],
                'source_url': 'https://example.com/recipe',
              }),
              200,
            );
          case '/api/v1/recipes/spoonacular/3/save/':
            savedId = 56;
            return http.Response('{"id":56}', 201);
          case '/api/v1/recipes/56/':
            savedId = null;
            return http.Response('', 204);
          default:
            return http.Response('{"detail":"Not found"}', 404);
        }
      }),
    );
    await _open(tester, client);

    final view = find.widgetWithText(FilledButton, 'View recipe');
    await tester.scrollUntilVisible(
      view.hitTestable(),
      200,
      scrollable: _resultsScroll,
    );
    await tester.tap(view);
    await tester.pumpAndSettle();
    expect(find.text('About this recipe'), findsOneWidget);
    expect(find.text('A warm carrot and ginger soup.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save recipe'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(FilledButton, 'Remove bookmark'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Back to results'));
    await tester.pumpAndSettle();
    final remove = find.byTooltip('Remove bookmark');
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Save recipe'), findsOneWidget);
    expect(operations, [
      'GET /api/v1/recipes/discover/',
      'GET /api/v1/recipes/spoonacular/3/',
      'POST /api/v1/recipes/spoonacular/3/save/',
      'DELETE /api/v1/recipes/56/',
    ]);
  });

  testWidgets('Home Recipes opens Discover after sign-in', (tester) async {
    final client = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/auth/token/':
            return http.Response('{"token":"local-session"}', 200);
          case '/api/v1/user/':
            return http.Response(
              '{"id":1,"username":"cook","email":"cook@example.com","date_of_birth":"2000-01-01"}',
              200,
            );
          case '/api/v1/recipes/discover/':
            expect(request.headers['Authorization'], 'Token local-session');
            return _page('Carrot soup', 3);
          default:
            return http.Response('{"detail":"Not found"}', 404);
        }
      }),
    );
    await tester.pumpWidget(HefMobileApp(apiClient: client));
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tester.enterText(find.byType(TextFormField).first, 'cook');
    await tester.enterText(find.byType(TextFormField).last, 'test-password');
    final login = find.widgetWithText(ElevatedButton, 'Login');
    await tester.ensureVisible(login);
    await tester.pumpAndSettle();
    await tester.tap(login);
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDiscoverPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Carrot soup'),
      160,
      scrollable: _resultsScroll,
    );
  });

  testWidgets('search, filters, sorting and Load more use the current query', (
    tester,
  ) async {
    final requests = <Uri>[];
    final stale = Completer<http.Response>();
    final client = ApiClient(
      client: MockClient((request) async {
        requests.add(request.url);
        final params = request.url.queryParameters;
        final query = params['query'] ?? '';
        if (query == 'old') return stale.future;
        if (params['offset'] == '6') return _page('Lemon tofu', 2);
        if (query == 'tofu') return _page('Roasted tofu', 1, next: 6);
        return _page('Carrot soup', 3);
      }),
    );
    await _open(tester, client);
    expect(find.text('Carrot soup'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'old');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField), 'tofu');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    stale.complete(_page('Old result', 4));
    await tester.pumpAndSettle();
    expect(find.text('Old result'), findsNothing);
    expect(find.text('Roasted tofu'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Vegan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Under 30 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort by: Popularity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort by: Cooking time').last);
    await tester.pumpAndSettle();

    final more = find.widgetWithText(FilledButton, 'Load more recipes');
    await tester.scrollUntilVisible(
      more.hitTestable(),
      240,
      scrollable: _resultsScroll,
    );
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'query': 'tofu',
      'diet': 'vegan',
      'max_ready_time': '29',
      'sort': 'time',
      'offset': '6',
    });
    await tester.scrollUntilVisible(
      find.text('Showing 2 of 2 recipes'),
      200,
      scrollable: _resultsScroll,
    );
    expect(find.text('Lemon tofu'), findsOneWidget);
    expect(find.text('Load more recipes'), findsNothing);
  });

  testWidgets(
    'a DRF outage can be retried and an expired token asks for login',
    (tester) async {
      var requests = 0;
      final client = ApiClient(
        client: MockClient((request) async {
          requests++;
          if (requests == 1) {
            return http.Response('{"detail":"Unavailable"}', 502);
          }
          return http.Response('{"detail":"Invalid token"}', 401);
        }),
      );
      final auth = await _open(tester, client);
      final retry = find.widgetWithText(TextButton, 'Try again');
      await tester.scrollUntilVisible(
        retry.hitTestable(),
        160,
        scrollable: _resultsScroll,
      );
      expect(find.textContaining('Spoonacular is unavailable'), findsOneWidget);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(auth.isLoggedIn, isFalse);
      expect(find.text('Sign in to explore recipes'), findsOneWidget);
    },
  );
}

Finder get _resultsScroll => find
    .descendant(
      of: find.byType(CustomScrollView),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    )
    .first;

Future<AuthState> _open(WidgetTester tester, ApiClient client) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final auth = AuthState(client, initialToken: 'local-session');
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: client),
        ChangeNotifierProvider<AuthState>.value(value: auth),
      ],
      child: MaterialApp(theme: lightTheme, home: const RecipeDiscoverPage()),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

http.Response _page(String title, int id, {int? next, int? savedId}) =>
    http.Response(
      jsonEncode({
        'count': 2,
        'next_offset': next,
        'results': [
          {
            'spoonacular_id': id,
            'title': title,
            'category': 'Recipe',
            'servings': 2,
            'ready_in_minutes': 25,
            'health_score': 75,
            'diets': ['vegan'],
            'image_url': null,
            'saved_id': savedId,
            'nutrition': {
              'nutrients': [
                {'name': 'Calories', 'amount': 250, 'unit': 'kcal'},
              ],
            },
          },
        ],
      }),
      200,
    );
