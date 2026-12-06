import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/main.dart';
import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/widgets/recipe_author_form.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Form validates weights and passes draft and analyze choices', (
    tester,
  ) async {
    final submissions = <({RecipeAuthorInput input, bool analyze})>[];
    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecipeAuthorForm(
              onSubmit: (input, analyze) async =>
                  submissions.add((input: input, analyze: analyze)),
            ),
          ),
        ),
      ),
    );

    await _type(tester, 'e.g. Roasted Vegetable Quinoa Bowl', 'Carrot soup');
    await _type(tester, 'Search ingredient…', 'Carrot');
    await _type(tester, 'e.g. 100', '1,005');
    await _tap(tester, 'Save as draft');
    expect(submissions, isEmpty);
    expect(find.textContaining('0.01 to 10,000 g'), findsOneWidget);

    await _type(tester, 'e.g. 100', '100,25');
    await _tap(tester, '+ Add step');
    await _type(tester, 'Step 2', 'Simmer.');
    await _tap(tester, 'Save as draft');
    expect(submissions.single.analyze, isFalse);
    expect(submissions.single.input.ingredients?.single.weightGrams, '100.25');
    expect(submissions.single.input.instructions, 'Simmer.');

    await _tap(tester, 'Analyze recipe');
    expect(submissions.last.analyze, isTrue);
    await _tap(tester, 'Clear form');
    expect(find.text('Carrot soup'), findsNothing);
    expect(find.text('Carrot'), findsNothing);
  });
}

Future<void> _type(WidgetTester tester, String hint, String text) async {
  final input = find
      .byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.hintText == hint,
      )
      .first;
  await tester.ensureVisible(input);
  await tester.enterText(input, text);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
