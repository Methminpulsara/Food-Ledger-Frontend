import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class NetworkException implements Exception {
  const NetworkException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// REST client for the simple FoodLedger backend.
///
/// After login the API associates food records with the returned account ID
/// using the X-User-Id request header.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String baseUrl = 'http://10.53.13.160:8080';
  int? userId;

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool accountRequired = true,
  }) async {
    if (accountRequired && (userId == null || userId! <= 0)) {
      throw const ApiException(400, 'Please sign in to your FoodLedger account.');
    }

    final normalizedBase = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    var uri = Uri.parse('$normalizedBase$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    if (accountRequired) {
      request.headers['X-User-Id'] = userId.toString();
    }

    try {
      final streamed = await _client.send(request).timeout(const Duration(seconds: 10));
      final response = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 10));
      final responseText = response.body.trim();
      dynamic decoded;

      if (responseText.isNotEmpty) {
        try {
          decoded = jsonDecode(responseText);
        } on FormatException {
          throw ApiException(response.statusCode, 'The backend returned an invalid response.');
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      var message = 'Request failed (${response.statusCode}).';
      if (decoded is Map) {
        final serverMessage = decoded['message'];
        if (serverMessage != null && serverMessage.toString().trim().isNotEmpty) {
          message = serverMessage.toString();
        }
        final validationErrors = decoded['validationErrors'];
        if (validationErrors is Map && validationErrors.isNotEmpty) {
          message = validationErrors.entries
              .map((entry) => '${entry.key}: ${entry.value}')
              .join('\n');
        }
      }
      throw ApiException(response.statusCode, message);
    } on SocketException {
      throw const NetworkException(
        'Cannot reach the backend. Check that it is running and the server address is correct.',
      );
    } on TimeoutException {
      throw const NetworkException('The backend did not respond in time.');
    } on http.ClientException {
      throw const NetworkException('A network error occurred while contacting the backend.');
    }
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final result = await _request(
      'POST',
      '/api/auth/register',
      accountRequired: false,
      body: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final result = await _request(
      'POST',
      '/api/auth/login',
      accountRequired: false,
      body: {'email': email.trim(), 'password': password},
    );
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> health() async {
    final result = await _request('GET', '/api/health', accountRequired: false);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<Map<String, dynamic>>> getItems({
    String search = '',
    String category = '',
    bool favoritesOnly = false,
  }) async {
    final query = <String, String>{};
    if (search.trim().isNotEmpty) query['search'] = search.trim();
    if (category.trim().isNotEmpty) query['category'] = category.trim();
    if (favoritesOnly) query['favoritesOnly'] = 'true';

    final result = await _request(
      'GET',
      '/api/items',
      query: query.isEmpty ? null : query,
    );
    return (result as List)
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getItem(int id) async {
    final result = await _request('GET', '/api/items/$id');
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> getSummary() async {
    final result = await _request('GET', '/api/items/summary');
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> createItem(Map<String, dynamic> data) async {
    final result = await _request('POST', '/api/items', body: data);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> updateItem(int id, Map<String, dynamic> data) async {
    final result = await _request('PUT', '/api/items/$id', body: data);
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> toggleFavorite(int id) async {
    final result = await _request('PATCH', '/api/items/$id/favorite');
    return Map<String, dynamic>.from(result as Map);
  }

  Future<void> deleteItem(int id) async {
    await _request('DELETE', '/api/items/$id');
  }

  Future<Map<String, dynamic>> sync({
    required String? lastSyncedAt,
    required List<Map<String, dynamic>> changes,
  }) async {
    final result = await _request(
      'POST',
      '/api/sync',
      body: {
        'lastSyncedAt': lastSyncedAt,
        'changes': changes,
      },
    );
    return Map<String, dynamic>.from(result as Map);
  }

  void dispose() => _client.close();
}
