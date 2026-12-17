import '../../models/food_item.dart';
import '../local/app_database.dart';
import '../remote/api_service.dart';

class SyncResult {
  const SyncResult({required this.syncedCount, required this.conflictCount, required this.serverTime});
  final int syncedCount;
  final int conflictCount;
  final String? serverTime;
}

class FoodRepository {
  FoodRepository({required this.database, required this.api});

  final AppDatabase database;
  final ApiService api;

  Future<List<FoodItem>> loadCached(String email, {bool favoritesOnly = false}) {
    return database.getItems(email, favoritesOnly: favoritesOnly);
  }

  Future<List<FoodItem>> pendingItems(String email) => database.getPending(email);
  Future<List<FoodItem>> conflicts(String email) => database.getConflicts(email);

  Future<bool> create(String email, FoodItem item) async {
    try {
      final response = await api.createItem(item.toCreateJson());
      await database.saveItem(email, FoodItem.fromApi(response));
      return true;
    } on NetworkException {
      await database.saveItem(email, item.copyWith(isDirty: true, syncState: 'pending'));
      return false;
    } on ApiException catch (error) {
      if (error.statusCode != 409) rethrow;
      // A previous create may have reached the server even if its response was lost.
      // Keep the same clientId and let /api/sync acknowledge or report a conflict.
      await database.saveItem(email, item.copyWith(isDirty: true, syncState: 'pending'));
      return true;
    }
  }

  Future<bool> update(String email, FoodItem item) async {
    if (item.remoteId != null && !item.isDirty) {
      try {
        final response = await api.updateItem(item.remoteId!, item.toUpdateJson());
        await database.saveItem(email, FoodItem.fromApi(response));
        return true;
      } on NetworkException {
        // Save locally; the next sync applies the update using baseVersion.
      } on ApiException catch (error) {
        if (error.statusCode != 409) rethrow;
        final base = item.baseVersion ?? item.serverVersion;
        await database.saveItem(email, item.copyWith(
          isDirty: true,
          syncState: 'conflict',
          baseVersion: base,
          localVersion: base + 1,
        ));
        return true;
      }
    }
    final base = item.baseVersion ?? item.serverVersion;
    await database.saveItem(email, item.copyWith(
      isDirty: true,
      syncState: 'pending',
      baseVersion: base,
      localVersion: item.localVersion > base ? item.localVersion + 1 : base + 1,
    ));
    return false;
  }

  Future<bool> toggleFavorite(String email, FoodItem item) async {
    final changed = item.copyWith(isFavorite: !item.isFavorite);
    if (item.remoteId != null && !item.isDirty) {
      try {
        final response = await api.toggleFavorite(item.remoteId!);
        await database.saveItem(email, FoodItem.fromApi(response));
        return true;
      } on NetworkException {
        // Queue the exact new favourite value for sync.
      }
    }
    final base = item.baseVersion ?? item.serverVersion;
    await database.saveItem(email, changed.copyWith(
      isDirty: true,
      syncState: 'pending',
      baseVersion: item.remoteId == null ? item.baseVersion : base,
      localVersion: item.localVersion + 1,
    ));
    return false;
  }

  Future<bool> delete(String email, FoodItem item) async {
    if (item.remoteId == null && item.baseVersion == null && item.serverVersion == 1 && !item.isDirty) {
      await database.deleteLocal(email, item.clientId);
      return false;
    }
    if (item.remoteId != null && !item.isDirty) {
      try {
        await api.deleteItem(item.remoteId!);
        await database.saveItem(email, item.copyWith(
          isDeleted: true,
          isDirty: false,
          syncState: 'synced',
          serverVersion: item.serverVersion + 1,
          localVersion: item.serverVersion + 1,
          updatedAt: DateTime.now(),
        ));
        return true;
      } on NetworkException {
        // Keep a tombstone in SQLite until the sync endpoint acknowledges it.
      }
    }
    final base = item.baseVersion ?? item.serverVersion;
    await database.saveItem(email, item.copyWith(
      isDeleted: true,
      isDirty: true,
      syncState: 'pending',
      baseVersion: item.remoteId == null ? null : base,
      localVersion: item.localVersion + 1,
      updatedAt: DateTime.now(),
    ));
    return false;
  }

  Future<void> refreshFromApi(String email) async {
    final remoteItems = await api.getItems();
    for (final json in remoteItems) {
      final remote = FoodItem.fromApi(json);
      final local = await database.getByClientId(email, remote.clientId);
      if (local == null || !local.isDirty) {
        await database.saveItem(email, remote);
      }
    }
  }

  Future<void> refreshOne(String email, FoodItem item) async {
    if (item.remoteId == null || item.isDirty) return;
    final response = await api.getItem(item.remoteId!);
    await database.saveItem(email, FoodItem.fromApi(response));
  }

  Future<Map<String, dynamic>> fetchSummary() => api.getSummary();

  Future<SyncResult> syncPending(String email, int userId) async {
    final pending = await database.getPending(email);
    final cursorKey = 'sync_cursor_$userId';
    var cursor = await database.readMeta(cursorKey);
    var syncedCount = 0;
    var conflictCount = 0;

    if (pending.isEmpty) {
      final response = await api.sync(lastSyncedAt: cursor, changes: const []);
      final result = await _applySyncResponse(email, response);
      await database.writeMeta(cursorKey, (response['serverTime'] ?? '').toString());
      return SyncResult(
        syncedCount: result.$1,
        conflictCount: result.$2,
        serverTime: response['serverTime']?.toString(),
      );
    }

    for (var start = 0; start < pending.length; start += 500) {
      final end = (start + 500 < pending.length) ? start + 500 : pending.length;
      final batch = pending.sublist(start, end);
      final response = await api.sync(
        lastSyncedAt: cursor,
        changes: batch.map((item) => item.toSyncJson()).toList(),
      );
      final result = await _applySyncResponse(email, response);
      syncedCount += result.$1;
      conflictCount += result.$2;
      cursor = (response['serverTime'] ?? cursor ?? '').toString();
      await database.writeMeta(cursorKey, cursor!);
    }

    // Pull once more with no changes so that the final batch also gets a complete
    // server snapshot at the latest cursor, including deletion tombstones.
    final pull = await api.sync(lastSyncedAt: cursor, changes: const []);
    final pullResult = await _applySyncResponse(email, pull);
    conflictCount += pullResult.$2;
    final serverTime = (pull['serverTime'] ?? cursor ?? '').toString();
    if (serverTime.isNotEmpty) await database.writeMeta(cursorKey, serverTime);
    return SyncResult(syncedCount: syncedCount, conflictCount: conflictCount, serverTime: serverTime);
  }

  Future<(int, int)> _applySyncResponse(String email, Map<String, dynamic> response) async {
    final acknowledged = <String>{};
    final synced = (response['syncedItems'] as List? ?? const []);
    for (final entry in synced) {
      final json = Map<String, dynamic>.from(entry as Map);
      final item = FoodItem.fromApi(json);
      acknowledged.add(item.clientId);
      await database.saveItem(email, item);
    }

    final serverChanges = (response['serverChanges'] as List? ?? const []);
    for (final entry in serverChanges) {
      final remote = FoodItem.fromApi(Map<String, dynamic>.from(entry as Map));
      if (acknowledged.contains(remote.clientId)) {
        await database.saveItem(email, remote);
        continue;
      }
      final local = await database.getByClientId(email, remote.clientId);
      if (local == null || !local.isDirty) {
        await database.saveItem(email, remote);
      } else {
        final base = local.baseVersion;
        final changedOnServer = base == null || base != remote.serverVersion;
        if (changedOnServer) {
          await database.saveItem(email, local.copyWith(
            remoteId: remote.remoteId,
            syncState: 'conflict',
            isDirty: true,
          ));
        }
      }
    }

    final conflicts = (response['conflicts'] as List? ?? const []).map((e) => e.toString()).toList();
    for (final conflict in conflicts) {
      final marker = RegExp(r'clientId=([^:]+):').firstMatch(conflict);
      if (marker == null) continue;
      final clientId = marker.group(1)?.trim();
      if (clientId == null) continue;
      final local = await database.getByClientId(email, clientId);
      if (local != null) {
        await database.saveItem(email, local.copyWith(syncState: 'conflict', isDirty: true));
      }
    }
    return (synced.length, conflicts.length);
  }

  Future<FoodItem> _findServerCopy(String clientId) async {
    // A full sync snapshot also contains soft-deleted rows (tombstones), while
    // GET /api/items/{id} intentionally hides deleted records.
    final response = await api.sync(lastSyncedAt: null, changes: const []);
    final serverChanges = (response['serverChanges'] as List? ?? const []);
    for (final entry in serverChanges) {
      final remote = FoodItem.fromApi(Map<String, dynamic>.from(entry as Map));
      if (remote.clientId == clientId) return remote;
    }
    throw const ApiException(404, 'The server copy could not be found.');
  }

  Future<void> resolveConflictUseServer(String email, FoodItem local) async {
    final remote = await _findServerCopy(local.clientId);
    await database.saveItem(email, remote);
  }

  Future<void> resolveConflictKeepLocal(String email, FoodItem local) async {
    final remote = await _findServerCopy(local.clientId);
    final base = remote.serverVersion;
    await database.saveItem(email, local.copyWith(
      remoteId: remote.remoteId,
      serverVersion: base,
      baseVersion: base,
      localVersion: base + 1,
      isDirty: true,
      syncState: 'pending',
    ));
  }
}
