class FoodItem {
  const FoodItem({
    this.localId,
    this.remoteId,
    required this.clientId,
    required this.name,
    required this.category,
    this.description,
    required this.price,
    required this.quantity,
    this.calories,
    this.unit,
    this.isFavorite = false,
    this.isDeleted = false,
    this.serverVersion = 1,
    this.localVersion = 1,
    this.baseVersion,
    this.isDirty = false,
    this.syncState = 'synced',
    this.createdAt,
    this.updatedAt,
  });

  final int? localId;
  final int? remoteId;
  final String clientId;
  final String name;
  final String category;
  final String? description;
  final double price;
  final int quantity;
  final int? calories;
  final String? unit;
  final bool isFavorite;
  final bool isDeleted;
  final int serverVersion;
  final int localVersion;
  final int? baseVersion;
  final bool isDirty;
  final String syncState;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  double get totalValue => price * quantity;
  int get totalCalories => (calories ?? 0) * quantity;

  factory FoodItem.fromApi(Map<String, dynamic> json) {
    final version = _asInt(json['version']) ?? 1;
    return FoodItem(
      remoteId: _asInt(json['id']),
      clientId: (json['clientId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      description: json['description']?.toString(),
      price: _asDouble(json['price']),
      quantity: _asInt(json['quantity']) ?? 0,
      calories: _asInt(json['calories']),
      unit: json['unit']?.toString(),
      isFavorite: json['isFavorite'] == true,
      isDeleted: json['isDeleted'] == true,
      serverVersion: version,
      localVersion: version,
      baseVersion: null,
      isDirty: false,
      syncState: 'synced',
      createdAt: _asDateTime(json['createdAt']),
      updatedAt: _asDateTime(json['updatedAt']),
    );
  }

  factory FoodItem.fromDatabase(Map<String, Object?> row) {
    return FoodItem(
      localId: _asInt(row['local_id']),
      remoteId: _asInt(row['remote_id']),
      clientId: (row['client_id'] ?? '').toString(),
      name: (row['name'] ?? '').toString(),
      category: (row['category'] ?? '').toString(),
      description: row['description']?.toString(),
      price: _asDouble(row['price']),
      quantity: _asInt(row['quantity']) ?? 0,
      calories: _asInt(row['calories']),
      unit: row['unit']?.toString(),
      isFavorite: _asInt(row['is_favorite']) == 1,
      isDeleted: _asInt(row['is_deleted']) == 1,
      serverVersion: _asInt(row['server_version']) ?? 1,
      localVersion: _asInt(row['local_version']) ?? 1,
      baseVersion: _asInt(row['base_version']),
      isDirty: _asInt(row['is_dirty']) == 1,
      syncState: (row['sync_state'] ?? 'synced').toString(),
      createdAt: _asDateTime(row['created_at']),
      updatedAt: _asDateTime(row['updated_at']),
    );
  }

  Map<String, Object?> toDatabase(String ownerEmail) => {
        'owner_email': ownerEmail,
        'remote_id': remoteId,
        'client_id': clientId,
        'name': name,
        'category': category,
        'description': description,
        'price': price.toStringAsFixed(2),
        'quantity': quantity,
        'calories': calories,
        'unit': unit,
        'is_favorite': isFavorite ? 1 : 0,
        'is_deleted': isDeleted ? 1 : 0,
        'server_version': serverVersion,
        'local_version': localVersion,
        'base_version': baseVersion,
        'is_dirty': isDirty ? 1 : 0,
        'sync_state': syncState,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  Map<String, dynamic> toCreateJson() => {
        'clientId': clientId,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'quantity': quantity,
        'calories': calories,
        'unit': unit,
        'isFavorite': isFavorite,
      };

  Map<String, dynamic> toUpdateJson() => {
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'quantity': quantity,
        'calories': calories,
        'unit': unit,
        'isFavorite': isFavorite,
        'version': serverVersion,
      };

  Map<String, dynamic> toSyncJson() => {
        'clientId': clientId,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'quantity': quantity,
        'calories': calories,
        'unit': unit,
        'isFavorite': isFavorite,
        'isDeleted': isDeleted,
        'version': localVersion,
        if (baseVersion != null) 'baseVersion': baseVersion,
      };

  FoodItem copyWith({
    int? localId,
    int? remoteId,
    String? name,
    String? category,
    String? description,
    bool clearDescription = false,
    double? price,
    int? quantity,
    int? calories,
    bool clearCalories = false,
    String? unit,
    bool clearUnit = false,
    bool? isFavorite,
    bool? isDeleted,
    int? serverVersion,
    int? localVersion,
    int? baseVersion,
    bool clearBaseVersion = false,
    bool? isDirty,
    String? syncState,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FoodItem(
      localId: localId ?? this.localId,
      remoteId: remoteId ?? this.remoteId,
      clientId: clientId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: clearDescription ? null : (description ?? this.description),
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      calories: clearCalories ? null : (calories ?? this.calories),
      unit: clearUnit ? null : (unit ?? this.unit),
      isFavorite: isFavorite ?? this.isFavorite,
      isDeleted: isDeleted ?? this.isDeleted,
      serverVersion: serverVersion ?? this.serverVersion,
      localVersion: localVersion ?? this.localVersion,
      baseVersion: clearBaseVersion ? null : (baseVersion ?? this.baseVersion),
      isDirty: isDirty ?? this.isDirty,
      syncState: syncState ?? this.syncState,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static int? _asInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static double _asDouble(Object? value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
