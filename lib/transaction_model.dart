import 'package:uuid/uuid.dart';

final _uuid = Uuid();

class FuelLog {
  final String id;
  final String? userId;
  final DateTime date;
  final int odometer;
  final double liters;
  final double cost;
  final bool isFull;
  final String? tag; // Optional tag to name the refuel log
  final int index; // Index based on odometer reading for proper sorting
  final DateTime createdAt;
  final DateTime updatedAt;

  FuelLog({
    String? id,
    this.userId,
    required this.date,
    required this.odometer,
    required this.liters,
    required this.cost,
    required this.isFull,
    this.tag,
    this.index = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  // Flexible factory that accepts either a list (row-based) or a map (keyed JSON)
  factory FuelLog.fromJson(dynamic json) {
    // Row format: [Date, Odometer, Liters, Cost, FullTank, Tag]
    if (json is List) {
      return FuelLog(
        id: json.length > 7 && json[7]?.toString().isNotEmpty == true
            ? json[7].toString()
            : null,
        date: DateTime.parse(json[0].toString()),
        odometer: int.parse(json[1].toString()),
        liters: double.parse(json[2].toString()),
        cost: double.parse(json[3].toString()),
        isFull: json[4].toString().toLowerCase() == 'true',
        tag: json.length > 5 && json[5]?.toString().isNotEmpty == true ? json[5].toString() : null,
        index: json.length > 6 ? int.parse(json[6].toString()) : 0,
      );
    }

    // Map format: { 'date': ..., 'odometer': ..., ... }
    if (json is Map) {
      final dateVal = json['date'] ??
          json['Date'] ??
          json['timestamp'] ??
          json['Timestamp'];
      final odometerVal =
          json['odometer'] ?? json['Odometer'] ?? json['odometer_km'];
      final litersVal = json['liters'] ?? json['Liters'] ?? json['fuel_liters'];
      final costVal = json['cost'] ?? json['Cost'] ?? json['amount'];
      final isFullVal = json['isFull'] ?? json['is_full'] ?? json['FullTank'];
      final tagVal = json['tag'] ?? json['Tag'];
      final indexVal = json['index'] ?? json['sort_index'] ?? json['Index'] ?? 0;
      final idVal = json['id'] ?? json['Id'];
      final userIdVal = json['userId'] ?? json['user_id'];
      final createdAtVal = json['createdAt'] ?? json['created_at'];
      final updatedAtVal = json['updatedAt'] ?? json['updated_at'];

      return FuelLog(
        id: idVal?.toString().isNotEmpty == true ? idVal.toString() : null,
        userId:
            userIdVal?.toString().isNotEmpty == true ? userIdVal.toString() : null,
        date: DateTime.parse(dateVal.toString()),
        odometer: int.parse(odometerVal.toString()),
        liters: double.parse(litersVal.toString()),
        cost: double.parse(costVal.toString()),
        isFull: isFullVal.toString().toLowerCase() == 'true',
        tag: tagVal?.toString().isNotEmpty == true ? tagVal.toString() : null,
        index: int.parse(indexVal.toString()),
        createdAt: createdAtVal == null
            ? null
            : DateTime.parse(createdAtVal.toString()).toUtc(),
        updatedAt: updatedAtVal == null
            ? null
            : DateTime.parse(updatedAtVal.toString()).toUtc(),
      );
    }

    throw Exception('Unsupported FuelLog json format: ${json.runtimeType}');
  }

  // Method to convert FuelLog to JSON (for sending to Google Sheets)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'date': date.toIso8601String(),
      'odometer': odometer,
      'liters': liters,
      'cost': cost,
      'isFull': isFull,
      'tag': tag,
      'index': index,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabaseJson(String ownerId) {
    return {
      'id': id,
      'user_id': ownerId,
      'date': date.toIso8601String(),
      'odometer': odometer,
      'liters': liters,
      'cost': cost,
      'is_full': isFull,
      'tag': tag,
      'sort_index': index,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  FuelLog copyWith({
    String? userId,
    DateTime? date,
    int? odometer,
    double? liters,
    double? cost,
    bool? isFull,
    String? tag,
    int? index,
    DateTime? updatedAt,
  }) {
    return FuelLog(
      id: id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      odometer: odometer ?? this.odometer,
      liters: liters ?? this.liters,
      cost: cost ?? this.cost,
      isFull: isFull ?? this.isFull,
      tag: tag ?? this.tag,
      index: index ?? this.index,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ServiceRecord {
  final String id;
  final String? userId;
  final DateTime date;
  final int odometer;
  final double cost;
  final int index; // Index based on odometer reading for proper sorting
  final DateTime createdAt;
  final DateTime updatedAt;

  ServiceRecord({
    String? id,
    this.userId,
    required this.date,
    required this.odometer,
    required this.cost,
    this.index = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now().toUtc(),
        updatedAt = updatedAt ?? DateTime.now().toUtc();

  factory ServiceRecord.fromJson(dynamic json) {
    if (json is Map) {
      final idVal = json['id'] ?? json['Id'];
      final userIdVal = json['userId'] ?? json['user_id'];
      final createdAtVal = json['createdAt'] ?? json['created_at'];
      final updatedAtVal = json['updatedAt'] ?? json['updated_at'];

      return ServiceRecord(
        id: idVal?.toString().isNotEmpty == true ? idVal.toString() : null,
        userId:
            userIdVal?.toString().isNotEmpty == true ? userIdVal.toString() : null,
        date: DateTime.parse(json['date'] ?? json['Date'] ?? ''),
        odometer: int.parse(json['odometer']?.toString() ??
            json['Odometer']?.toString() ??
            '0'),
        cost: double.parse(
            json['cost']?.toString() ?? json['Cost']?.toString() ?? '0'),
        index: int.parse(json['index']?.toString() ??
            json['sort_index']?.toString() ??
            json['Index']?.toString() ??
            '0'),
        createdAt: createdAtVal == null
            ? null
            : DateTime.parse(createdAtVal.toString()).toUtc(),
        updatedAt: updatedAtVal == null
            ? null
            : DateTime.parse(updatedAtVal.toString()).toUtc(),
      );
    }
    throw Exception(
        'Unsupported ServiceRecord json format: ${json.runtimeType}');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'date': date.toIso8601String(),
      'odometer': odometer,
      'cost': cost,
      'index': index,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabaseJson(String ownerId) {
    return {
      'id': id,
      'user_id': ownerId,
      'date': date.toIso8601String(),
      'odometer': odometer,
      'cost': cost,
      'sort_index': index,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ServiceRecord copyWith({
    String? userId,
    DateTime? date,
    int? odometer,
    double? cost,
    int? index,
    DateTime? updatedAt,
  }) {
    return ServiceRecord(
      id: id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      odometer: odometer ?? this.odometer,
      cost: cost ?? this.cost,
      index: index ?? this.index,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
