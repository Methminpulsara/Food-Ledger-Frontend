import 'package:flutter_test/flutter_test.dart';
import 'package:foodledger/models/user_session.dart';

void main() {
  group('Simple backend account response', () {
    test('reads userId, fullName and email', () {
      final session = UserSession.fromApi({
        'userId': 17,
        'fullName': 'Test Account',
        'email': 'account@example.com',
      });

      expect(session.userId, 17);
      expect(session.fullName, 'Test Account');
      expect(session.email, 'account@example.com');
    });

    test('rejects a response without the backend account ID', () {
      expect(
        () => UserSession.fromApi({
          'fullName': 'Test Account',
          'email': 'account@example.com',
        }),
        throwsFormatException,
      );
    });
  });
}
