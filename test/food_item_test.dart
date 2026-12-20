import 'package:flutter_test/flutter_test.dart';
import 'package:foodledger/models/food_item.dart';

void main() {
  group('FoodItem backend contract', () {
    test('reads the backend response fields without inventing values', () {
      final item = FoodItem.fromApi({
        'id': 12,
        'clientId': 'device-generated-id',
        'name': 'User entered item',
        'category': 'User entered category',
        'description': null,
        'price': 45.75,
        'quantity': 3,
        'calories': null,
        'unit': 'packs',
        'isFavorite': true,
        'isDeleted': false,
        'version': 4,
        'createdAt': '2026-12-19T10:00:00',
        'updatedAt': '2026-12-19T10:30:00',
      });

      expect(item.remoteId, 12);
      expect(item.clientId, 'device-generated-id');
      expect(item.name, 'User entered item');
      expect(item.price, 45.75);
      expect(item.quantity, 3);
      expect(item.serverVersion, 4);
      expect(item.localVersion, 4);
      expect(item.isFavorite, isTrue);
      expect(item.calories, isNull);
    });

    test('update payload sends the server version required by PUT', () {
      const item = FoodItem(
        clientId: 'item-1',
        name: 'Test item',
        category: 'Category A',
        price: 120.50,
        quantity: 2,
        serverVersion: 6,
        localVersion: 6,
      );

      final json = item.toUpdateJson();
      expect(json['version'], 6);
      expect(json['name'], 'Test item');
      expect(json['price'], 120.50);
      expect(json.containsKey('clientId'), isFalse);
    });

    test('offline sync payload includes stable client id, local version and base version', () {
      const item = FoodItem(
        clientId: 'persistent-client-id',
        name: 'Test item two',
        category: 'Dairy',
        price: 450,
        quantity: 1,
        serverVersion: 3,
        localVersion: 4,
        baseVersion: 3,
        isDirty: true,
      );

      final json = item.toSyncJson();
      expect(json['clientId'], 'persistent-client-id');
      expect(json['version'], 4);
      expect(json['baseVersion'], 3);
      expect(json['isDeleted'], isFalse);
    });
  });
}
