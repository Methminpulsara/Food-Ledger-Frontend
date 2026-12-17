import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/local/app_database.dart';
import '../data/remote/api_service.dart';
import '../data/repositories/food_repository.dart';
import '../models/food_item.dart';
import '../models/user_session.dart';

class AppController extends ChangeNotifier {
  AppController({AppDatabase? database, ApiService? api})
      : _database = database ?? AppDatabase.instance,
        _api = api ?? ApiService() {
    _repository = FoodRepository(database: _database, api: _api);
  }

  final AppDatabase _database;
  final ApiService _api;
  late final FoodRepository _repository;
  final Uuid _uuid = const Uuid();

  UserSession? session;
  List<FoodItem> items = [];
  Map<String, dynamic> summary = {};
  bool initialized = false;
  bool loading = false;
  bool syncing = false;
  bool isOnline = false;
  String? lastError;
  String? lastSyncTime;
  String apiBaseUrl = 'http://10.53.13.160:8080';
  int lastSyncCount = 0;
  int lastConflictCount = 0;

  bool get isAuthenticated => session != null;
  int get pendingCount => items.where((item) => item.isDirty).length;
  int get conflictCount => items.where((item) => item.syncState == 'conflict').length;
  List<FoodItem> get activeItems => items.where((item) => !item.isDeleted).toList();
  List<FoodItem> get favoriteItems => activeItems.where((item) => item.isFavorite).toList();
  List<FoodItem> get recentItems {
    final sorted = activeItems.toList()
      ..sort((a, b) => (b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
    return sorted.take(5).toList();
  }

  List<String> get categories {
    final values = activeItems.map((item) => item.category.trim()).where((value) => value.isNotEmpty).toSet().toList();
    values.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return values;
  }

  List<FoodItem> get conflictItems => items.where((item) => item.syncState == 'conflict').toList();

  Future<void> initialize() async {
    await _database.database;
    apiBaseUrl = await _database.readMeta('api_base_url') ?? apiBaseUrl;
    _api.baseUrl = apiBaseUrl;
    final email = await _database.readMeta('session_email');
    final fullName = await _database.readMeta('session_full_name');
    final userId = int.tryParse((await _database.readMeta('session_user_id')) ?? '') ?? 0;
    if (userId > 0 && email != null && email.isNotEmpty) {
      lastSyncTime = await _database.readMeta('last_sync_display_$userId');
      session = UserSession(
        userId: userId,
        fullName: fullName ?? '',
        email: email,
      );
      _api.userId = userId;
      await _reloadItems();
    }
    initialized = true;
    notifyListeners();
    // Show cached data immediately. Synchronisation runs after the first frame,
    // so a missing network does not block opening the app.
    if (session != null) unawaited(refreshData(showLoading: false));
  }

  Future<void> signIn({required String email, required String password}) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final response = await _api.login(email: email.trim(), password: password);
      await _saveSession(UserSession.fromApi(response));
      await _afterAuthentication();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final response = await _api.register(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      await _saveSession(UserSession.fromApi(response));
      await _afterAuthentication();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _saveSession(UserSession value) async {
    if (value.userId <= 0 || value.email.isEmpty) {
      throw const ApiException(500, 'The backend returned an incomplete account response.');
    }
    session = value;
    _api.userId = value.userId;
    await _database.writeMeta('session_user_id', value.userId.toString());
    await _database.writeMeta('session_full_name', value.fullName);
    await _database.writeMeta('session_email', value.email);
  }

  Future<void> _afterAuthentication() async {
    await _reloadItems();
    try {
      await refreshData(showLoading: false);
    } on NetworkException {
      isOnline = false;
      await _reloadItems();
    }
  }

  Future<void> signOut() async {
    await _database.deleteMeta('session_user_id');
    await _database.deleteMeta('session_full_name');
    await _database.deleteMeta('session_email');
    _api.userId = null;
    session = null;
    items = [];
    summary = {};
    lastError = null;
    notifyListeners();
  }

  Future<void> refreshData({bool showLoading = true}) async {
    final current = session;
    if (current == null) return;
    if (showLoading) loading = true;
    lastError = null;
    notifyListeners();
    try {
      final result = await _repository.syncPending(current.email, current.userId);
      lastSyncTime = result.serverTime ?? lastSyncTime;
      if (lastSyncTime != null) {
        await _database.writeMeta('last_sync_display_${current.userId}', lastSyncTime!);
      }
      lastSyncCount = result.syncedCount;
      lastConflictCount = result.conflictCount;
      await _repository.refreshFromApi(current.email);
      summary = await _repository.fetchSummary();
      isOnline = true;
    } on NetworkException {
      isOnline = false;
      summary = _buildLocalSummary();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await signOut();
      } else {
        if (error.statusCode >= 500) isOnline = false;
        lastError = error.message;
        summary = _buildLocalSummary();
      }
    } catch (error) {
      lastError = error.toString();
      summary = _buildLocalSummary();
    } finally {
      await _reloadItems();
      if (showLoading) loading = false;
      notifyListeners();
    }
  }

  Future<void> syncNow() async {
    if (session == null || syncing) return;
    syncing = true;
    lastError = null;
    notifyListeners();
    try {
      final result = await _repository.syncPending(session!.email, session!.userId);
      lastSyncTime = result.serverTime ?? lastSyncTime;
      if (lastSyncTime != null) {
        await _database.writeMeta('last_sync_display_${session!.userId}', lastSyncTime!);
      }
      lastSyncCount = result.syncedCount;
      lastConflictCount = result.conflictCount;
      await _repository.refreshFromApi(session!.email);
      summary = await _repository.fetchSummary();
      isOnline = true;
    } on NetworkException catch (error) {
      isOnline = false;
      lastError = error.message;
      summary = _buildLocalSummary();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await signOut();
      } else {
        if (error.statusCode >= 500) isOnline = false;
        lastError = error.message;
      }
    } catch (error) {
      lastError = error.toString();
    } finally {
      await _reloadItems();
      syncing = false;
      notifyListeners();
    }
  }

  Future<bool> testConnection() async {
    try {
      await _api.health();
      isOnline = true;
      lastError = null;
      notifyListeners();
      return true;
    } on NetworkException catch (error) {
      isOnline = false;
      lastError = error.message;
      notifyListeners();
      return false;
    } on ApiException catch (error) {
      isOnline = false;
      lastError = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> saveApiBaseUrl(String value) async {
    final cleaned = value.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(cleaned);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const FormatException('Enter a valid backend URL, for example http://10.53.13.160:8080');
    }
    apiBaseUrl = cleaned;
    _api.baseUrl = cleaned;
    await _database.writeMeta('api_base_url', cleaned);
    notifyListeners();
  }

  Future<void> createItem({
    required String name,
    required String category,
    required double price,
    required int quantity,
    String? description,
    int? calories,
    String? unit,
    bool isFavorite = false,
  }) async {
    final current = _requireSession();
    final now = DateTime.now();
    final item = FoodItem(
      clientId: _uuid.v4(),
      name: name.trim(),
      category: category.trim(),
      description: _cleanOptional(description),
      price: price,
      quantity: quantity,
      calories: calories,
      unit: _cleanOptional(unit),
      isFavorite: isFavorite,
      serverVersion: 1,
      localVersion: 1,
      isDirty: false,
      syncState: 'synced',
      createdAt: now,
      updatedAt: now,
    );
    final online = await _repository.create(current.email, item);
    isOnline = online;
    await _reloadItems();
    await _refreshSummaryBestEffort();
  }

  Future<void> updateItem({
    required FoodItem existing,
    required String name,
    required String category,
    required double price,
    required int quantity,
    String? description,
    int? calories,
    String? unit,
    bool isFavorite = false,
  }) async {
    final current = _requireSession();
    final updated = existing.copyWith(
      name: name.trim(),
      category: category.trim(),
      description: _cleanOptional(description),
      clearDescription: _cleanOptional(description) == null,
      price: price,
      quantity: quantity,
      calories: calories,
      clearCalories: calories == null,
      unit: _cleanOptional(unit),
      clearUnit: _cleanOptional(unit) == null,
      isFavorite: isFavorite,
      updatedAt: DateTime.now(),
    );
    final online = await _repository.update(current.email, updated);
    isOnline = online;
    await _reloadItems();
    await _refreshSummaryBestEffort();
  }

  Future<void> toggleFavorite(FoodItem item) async {
    final current = _requireSession();
    final online = await _repository.toggleFavorite(current.email, item);
    isOnline = online;
    await _reloadItems();
    await _refreshSummaryBestEffort();
  }

  Future<void> deleteItem(FoodItem item) async {
    final current = _requireSession();
    final online = await _repository.delete(current.email, item);
    isOnline = online;
    await _reloadItems();
    await _refreshSummaryBestEffort();
  }

  Future<void> refreshItemDetails(FoodItem item) async {
    final current = session;
    if (current == null || item.remoteId == null || item.isDirty) return;
    try {
      await _repository.refreshOne(current.email, item);
      isOnline = true;
      await _reloadItems();
    } on NetworkException {
      isOnline = false;
    } on ApiException catch (error) {
      lastError = error.message;
    }
    notifyListeners();
  }

  Future<void> searchOnServer({String search = '', String category = '', bool favoritesOnly = false}) async {
    final current = session;
    if (current == null) return;
    try {
      final remote = await _api.getItems(search: search, category: category, favoritesOnly: favoritesOnly);
      for (final json in remote) {
        final item = FoodItem.fromApi(json);
        final local = await _database.getByClientId(current.email, item.clientId);
        if (local == null || !local.isDirty) await _database.saveItem(current.email, item);
      }
      isOnline = true;
      await _reloadItems();
    } on NetworkException {
      isOnline = false;
    } on ApiException catch (error) {
      lastError = error.message;
    }
    notifyListeners();
  }

  Future<void> resolveConflictKeepLocal(FoodItem item) async {
    final email = _requireSession().email;
    await _repository.resolveConflictKeepLocal(email, item);
    await syncNow();
  }

  Future<void> resolveConflictUseServer(FoodItem item) async {
    final email = _requireSession().email;
    await _repository.resolveConflictUseServer(email, item);
    await _reloadItems();
    await _refreshSummaryBestEffort();
  }

  Future<void> _refreshSummaryBestEffort() async {
    if (session == null) return;
    if (!isOnline) {
      summary = _buildLocalSummary();
      notifyListeners();
      return;
    }
    try {
      summary = await _repository.fetchSummary();
      isOnline = true;
    } on NetworkException {
      isOnline = false;
      summary = _buildLocalSummary();
    } on ApiException catch (error) {
      if (error.statusCode >= 500) isOnline = false;
      summary = _buildLocalSummary();
    }
    notifyListeners();
  }

  Future<void> _reloadItems() async {
    if (session == null) return;
    items = await _repository.loadCached(session!.email);
    if (summary.isEmpty) summary = _buildLocalSummary();
  }

  Map<String, dynamic> _buildLocalSummary() {
    final active = activeItems;
    final categoryMap = <String, int>{};
    var totalValue = 0.0;
    var totalCalories = 0;
    var favorites = 0;
    for (final item in active) {
      categoryMap[item.category] = (categoryMap[item.category] ?? 0) + 1;
      totalValue += item.totalValue;
      totalCalories += item.totalCalories;
      if (item.isFavorite) favorites++;
    }
    return {
      'totalItems': active.length,
      'favoriteItems': favorites,
      'totalCategories': categoryMap.length,
      'totalValue': totalValue,
      'totalCalories': totalCalories,
      'itemsByCategory': categoryMap,
    };
  }

  UserSession _requireSession() {
    final current = session;
    if (current == null) throw const ApiException(401, 'Please sign in again.');
    return current;
  }

  String? _cleanOptional(String? value) {
    final cleaned = value?.trim();
    return (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }
}
