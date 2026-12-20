import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodledger/data/remote/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('FoodLedger simple REST API contract', () {
    test('register and login use the simple account response, not token auth', () async {
      final seen = <http.Request>[];
      final client = MockClient((request) async {
        seen.add(request);
        return http.Response(
          jsonEncode({
            'userId': 8,
            'fullName': 'Test Account',
            'email': 'test@example.com',
          }),
          request.url.path.endsWith('/register') ? 201 : 200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(client: client);
      try {
        final registered = await api.register(
          fullName: 'Test Account',
          email: 'test@example.com',
          password: 'test-password',
        );
        final loggedIn = await api.login(
          email: 'test@example.com',
          password: 'test-password',
        );

        expect(registered['userId'], 8);
        expect(loggedIn['email'], 'test@example.com');
        expect(seen, hasLength(2));
        for (final request in seen) {
          expect(request.headers.containsKey('Authorization'), isFalse);
          expect(request.headers.containsKey('X-User-Id'), isFalse);
        }
        expect(jsonDecode(seen.first.body)['fullName'], 'Test Account');
      } finally {
        api.dispose();
      }
    });

    test('account data endpoints send X-User-Id and exact sync fields', () async {
      final seen = <http.Request>[];
      final client = MockClient((request) async {
        seen.add(request);
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        if (request.url.path == '/api/items' && request.method == 'GET') {
          return http.Response('[]', 200, headers: {'content-type': 'application/json'});
        }
        return http.Response(
          jsonEncode({
            'serverTime': '2026-12-20T10:00:00',
            'syncedItems': [],
            'serverChanges': [],
            'conflicts': [],
            'totalItems': 0,
            'favoriteItems': 0,
            'totalCategories': 0,
            'totalValue': 0.00,
            'totalCalories': 0,
            'itemsByCategory': {},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiService(client: client)..userId = 42;
      try {
        await api.health();
        await api.getItems(search: 'test', category: 'category-a', favoritesOnly: true);
        await api.getItem(3);
        await api.getSummary();
        await api.createItem({
          'clientId': 'client-test-1',
          'name': 'Test item',
          'category': 'Category A',
          'price': 10.25,
          'quantity': 2,
          'isFavorite': false,
        });
        await api.updateItem(3, {
          'name': 'Test item updated',
          'category': 'Category A',
          'price': 12.00,
          'quantity': 1,
          'version': 2,
        });
        await api.toggleFavorite(3);
        await api.deleteItem(3);
        await api.sync(lastSyncedAt: null, changes: const []);

        expect(seen.first.url.path, '/api/health');
        expect(seen.first.headers.containsKey('X-User-Id'), isFalse);

        final protectedRequests = seen.skip(1);
        expect(protectedRequests, isNotEmpty);
        for (final request in protectedRequests) {
          expect(request.headers['X-User-Id'], '42');
          expect(request.headers.containsKey('Authorization'), isFalse);
        }

        final listRequest = seen.firstWhere((request) => request.url.path == '/api/items');
        expect(listRequest.url.queryParameters['search'], 'test');
        expect(listRequest.url.queryParameters['category'], 'category-a');
        expect(listRequest.url.queryParameters['favoritesOnly'], 'true');

        final syncRequest = seen.firstWhere((request) => request.url.path == '/api/sync');
        final syncBody = jsonDecode(syncRequest.body) as Map<String, dynamic>;
        expect(syncBody.containsKey('lastSyncedAt'), isTrue);
        expect(syncBody['changes'], isEmpty);
      } finally {
        api.dispose();
      }
    });

    test('reads backend validation error messages', () async {
      final api = ApiService(
        client: MockClient((_) async => http.Response(
          jsonEncode({
            'status': 400,
            'message': 'One or more fields have invalid values',
            'validationErrors': {'name': 'Item name is required'},
          }),
          400,
          headers: {'content-type': 'application/json'},
        )),
      )..userId = 4;

      try {
        await expectLater(
          api.createItem({}),
          throwsA(
            isA<ApiException>()
                .having((error) => error.statusCode, 'statusCode', 400)
                .having((error) => error.message, 'message', contains('name: Item name is required')),
          ),
        );
      } finally {
        api.dispose();
      }
    });
  });
}
