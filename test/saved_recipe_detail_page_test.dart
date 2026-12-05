import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/pages/saved_recipe_detail_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Saved bookmark removal waits for confirmation and uses the local ID',
    (tester) async {
      final requests = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          requests.add('${request.method} ${request.url.path}');
          return http.Response('', 204);
        }),
      );
      final auth = AuthState(api, initialToken: 'session');
      addTearDown(auth.dispose);
      final summary = SavedRecipeSummary(
        id: 48,
        spoonacularId: 500,
        source: SavedRecipeSource.spoonacular,
        title: 'Carrot soup',
        servings: 2,
        readyInMinutes: 25,
        healthScore: 80,
        diets: const [],
        nutrients: const [],
        imageUrl: null,
        isDraft: false,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      final result = RecipeResult(
        recipe: summary,
        description: 'Soup',
        ingredients: const [],
        steps: const [],
        caloricBreakdown: const [],
        sourceUrl: null,
      );
      final deleted = <SavedRecipeSummary>[];
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: api),
            ChangeNotifierProvider<AuthState>.value(value: auth),
          ],
          child: MaterialApp(
            theme: lightTheme,
            initialRoute: '/saved',
            routes: {
              '/': (_) => const Scaffold(body: Text('Saved list')),
              '/saved': (_) => SavedRecipeDetailPage(
                token: 'session',
                id: 48,
                initial: result,
                onChanged: (_) {},
                onDeleted: deleted.add,
              ),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove bookmark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(requests, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Remove bookmark'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(requests, ['DELETE /api/v1/recipes/48/']);
      expect(deleted.single.spoonacularId, 500);
      expect(find.text('Saved list'), findsOneWidget);
    },
  );
}
