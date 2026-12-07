import 'package:flutter_test/flutter_test.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/services/ingredient_api.dart';

class _Call {
  _Call(this.method, this.path, this.body);

  final String method;
  final String path;
  final Object? body;
}

Map<String, dynamic> _json({int id = 1, String name = 'Milk'}) => {
  'id': id,
  'name': name,
  'category': 'Dairy & Eggs',
  'quantity': '1 pcs',
  'expiration_date': '2027-04-03',
  'image': null,
  'created_at': '2026-12-01T10:00:00Z',
};

void main() {
  final input = IngredientInput(
    name: 'Milk',
    category: 'Dairy & Eggs',
    quantity: '1 pcs',
    expirationDate: DateTime(2027, 4, 3),
  );

  late List<_Call> calls;
  late Object? response;
  late IngredientApi api;

  setUp(() {
    calls = [];
    response = null;
    api = IngredientApi((method, path, {body}) async {
      calls.add(_Call(method, path, body));
      return response;
    });
  });

  test('list parses a plain JSON list', () async {
    response = [_json(id: 1), _json(id: 2, name: 'Eggs')];

    final items = await api.list();

    expect(calls.single.method, 'GET');
    expect(calls.single.path, IngredientApi.basePath);
    expect(items.map((i) => i.name), ['Milk', 'Eggs']);
  });

  test('list parses a paginated response', () async {
    response = {
      'count': 1,
      'results': [_json()],
    };

    final items = await api.list();

    expect(items, hasLength(1));
    expect(items.first.id, 1);
  });

  test('list throws on an unexpected payload', () async {
    response = 'oops';

    expect(api.list(), throwsA(isA<IngredientApiException>()));
  });

  test('create POSTs the input and returns the saved ingredient', () async {
    response = _json(id: 9);

    final created = await api.create(input);

    expect(calls.single.method, 'POST');
    expect(calls.single.path, IngredientApi.basePath);
    expect(calls.single.body, input.toJson());
    expect(created.id, 9);
  });

  test('update PUTs to the detail path', () async {
    response = _json(id: 5);

    final updated = await api.update(5, input);

    expect(calls.single.method, 'PUT');
    expect(calls.single.path, '${IngredientApi.basePath}5/');
    expect(calls.single.body, input.toJson());
    expect(updated.id, 5);
  });

  test('delete DELETEs the detail path', () async {
    await api.delete(5);

    expect(calls.single.method, 'DELETE');
    expect(calls.single.path, '${IngredientApi.basePath}5/');
  });

  test('transport errors propagate', () async {
    final failing = IngredientApi((_, _, {body}) async => throw Exception('x'));

    expect(failing.list(), throwsException);
  });
}
