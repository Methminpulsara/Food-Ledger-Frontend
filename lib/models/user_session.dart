/// The simple account response returned by the FoodLedger backend.
class UserSession {
  const UserSession({
    required this.userId,
    required this.fullName,
    required this.email,
  });

  final int userId;
  final String fullName;
  final String email;

  factory UserSession.fromApi(Map<String, dynamic> json) {
    final rawId = json['userId'];
    final parsedId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    final fullName = (json['fullName'] ?? '').toString().trim();
    final email = (json['email'] ?? '').toString().trim();

    if (parsedId == null || parsedId <= 0 || fullName.isEmpty || email.isEmpty) {
      throw const FormatException(
        'The backend did not return userId, fullName and email as expected.',
      );
    }

    return UserSession(userId: parsedId, fullName: fullName, email: email);
  }
}
