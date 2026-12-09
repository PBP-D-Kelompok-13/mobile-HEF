import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/pages/profile_page.dart';
import 'package:hef_mobile/pages/recipe_discover_page.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:hef_mobile/widgets/profile_saved_recipes_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Profile previews the newest saved recipe and opens Saved directly',
    (tester) async {
      final calls = <Uri>[];
      var title = 'Latest Spoonacular recipe';
      final api = ApiClient(
        client: MockClient((request) async {
          calls.add(request.url);
          expect(request.headers['Authorization'], 'Token session');
          if (request.url.path == '/api/v1/user/') {
            return _json({
              'id': 1,
              'username': 'cook',
              'email': 'cook@example.test',
              'date_of_birth': '2000-01-01',
            });
          }
          expect(request.url.path, '/api/v1/recipes/');
          final params = request.url.queryParameters;
          if (params['limit'] == '1') {
            expect(params, {'sort': 'newest', 'limit': '1'});
            return _json({
              'count': 2,
              'next': null,
              'results': [
                {
                  'id': 12,
                  'source': 'spoonacular',
                  'title': title,
                  'servings': 2,
                  'is_draft': false,
                  'created_at': '2026-12-05T12:00:00',
                },
              ],
            });
          }
          return _json({'count': 0, 'next': null, 'results': []});
        }),
      );
      final auth = AuthState(api, initialToken: 'session');
      addTearDown(auth.dispose);
      tester.view.physicalSize = const Size(390, 1300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: api),
            ChangeNotifierProvider<AuthState>.value(value: auth),
            // The pantry card on the profile page gets an empty pantry from
            // a stub, so it never reaches the recipe-focused MockClient above.
            Provider<IngredientApi>.value(
              value: IngredientApi(
                (String method, String path, {Object? body}) async =>
                    <dynamic>[],
              ),
            ),
          ],
          child: MaterialApp(
            theme: lightTheme,
            home: const ProfilePage(),
            routes: {
              AppRoutes.recipeSaved: (_) => const RecipeDiscoverPage.saved(),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Pantry'), findsOneWidget);
      expect(find.text('Saved Recipes'), findsOneWidget);
      expect(find.text('Latest Spoonacular recipe'), findsOneWidget);
      expect(find.text('Date added'), findsOneWidget);
      expect(find.text('Dec 5, 2026'), findsOneWidget);

      // The profile now has several "View all →" links (pantry, saved
      // recipes); target the one inside the saved recipes card.
      final viewAll = find
          .descendant(
            of: find.byType(ProfileSavedRecipesCard),
            matching: find.widgetWithText(TextButton, 'View all →'),
          )
          .hitTestable();
      await tester.scrollUntilVisible(viewAll, 200);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.text('From Spoonacular'), findsOneWidget);
      expect(find.text('My recipes'), findsOneWidget);
      expect(
        calls.map((url) => url.path),
        isNot(contains('/api/v1/recipes/discover/')),
      );

      title = 'Newest after returning';
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Newest after returning'), findsOneWidget);
    },
  );
}

http.Response _json(Map<String, Object?> body) =>
    http.Response(jsonEncode(body), 200);
