import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/pages/saved_recipes_pane.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Saved shows both sources and paginates each group independently',
    (tester) async {
      final requests = <Map<String, String>>[];
      final client = ApiClient(
        client: MockClient((request) async {
          final query = request.url.queryParameters;
          requests.add(query);
          final own = query['source'] == 'own';
          final next = query['offset'] != null;
          final name = own
              ? (next ? 'Fresh salad' : 'Homemade soup')
              : 'Bookmarked pasta';
          return http.Response(
            jsonEncode({
              'count': own ? 4 : 1,
              'next': own && !next
                  ? 'http://localhost:8000/api/v1/recipes/?offset=3'
                  : null,
              'results': [
                {
                  'id': own ? (next ? 3 : 2) : 1,
                  'source': query['source'],
                  'title': name,
                  'servings': 2,
                  'is_draft': own && !next,
                  'created_at': '2026-12-05T14:00:00+07:00',
                },
              ],
            }),
            200,
          );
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
            home: Scaffold(
              body: SavedRecipesPane(
                token: 'session',
                revision: 0,
                onTab: (_) {},
                onView: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('From Spoonacular'), findsOneWidget);
      expect(find.text('Bookmarked pasta'), findsOneWidget);
      expect(find.text('My recipes'), findsOneWidget);
      expect(find.text('Homemade soup'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);

      final button = find.text('Load more');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Fresh salad'), findsOneWidget);
      expect(requests.last['source'], 'own');
      expect(requests.last['offset'], '3');

      await tester.enterText(find.byType(TextField), 'salad');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(requests.where((query) => query['query'] == 'salad').length, 2);

      tester.view.physicalSize = const Size(320, 1500);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(requests.last.containsKey('query'), isFalse);

      await tester.tap(find.byTooltip('Sort saved recipes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Title A–Z'));
      await tester.pumpAndSettle();
      expect(requests.last['sort'], 'title');
      expect(tester.takeException(), isNull);
    },
  );
}
