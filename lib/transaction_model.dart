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

  // Parses a Supabase `fuel_logs` row (snake_case keys, see supabase/schema.sql).
  factory FuelLog.fromJson(Map<String, dynamic> json) {
    final dateVal = json['date'];
    final odometerVal = json['odometer'];
    final litersVal = json['liters'];
    final costVal = json['cost'];
    if (dateVal == null || odometerVal == null || litersVal == null || costVal == null) {
      throw FormatException('FuelLog row is missing a required field: $json');
    }

    final idVal = json['id'];
    final userIdVal = json['user_id'];
    final tagVal = json['tag'];
    final indexVal = json['sort_index'];
    final createdAtVal = json['created_at'];
    final updatedAtVal = json['updated_at'];

    return FuelLog(
      id: idVal?.toString().isNotEmpty == true ? idVal.toString() : null,
      userId: userIdVal?.toString().isNotEmpty == true ? userIdVal.toString() : null,
      date: DateTime.parse(dateVal.toString()),
      odometer: int.parse(odometerVal.toString()),
      liters: double.parse(litersVal.toString()),
      cost: double.parse(costVal.toString()),
      isFull: json['is_full'].toString().toLowerCase() == 'true',
      tag: tagVal?.toString().isNotEmpty == true ? tagVal.toString() : null,
      index: indexVal == null ? 0 : int.parse(indexVal.toString()),
      createdAt: createdAtVal == null
          ? null
          : DateTime.parse(createdAtVal.toString()).toUtc(),
      updatedAt: updatedAtVal == null
          ? null
          : DateTime.parse(updatedAtVal.toString()).toUtc(),
    );
  }

  // Used for local JSON/CSV export -- not the shape sent to Supabase (see toSupabaseJson).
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

  // Parses a Supabase `service_records` row (snake_case keys, see supabase/schema.sql).
  factory ServiceRecord.fromJson(Map<String, dynamic> json) {
    final dateVal = json['date'];
    final odometerVal = json['odometer'];
    final costVal = json['cost'];
    if (dateVal == null || odometerVal == null || costVal == null) {
      throw FormatException('ServiceRecord row is missing a required field: $json');
    }

    final idVal = json['id'];
    final userIdVal = json['user_id'];
    final indexVal = json['sort_index'];
    final createdAtVal = json['created_at'];
    final updatedAtVal = json['updated_at'];

    return ServiceRecord(
      id: idVal?.toString().isNotEmpty == true ? idVal.toString() : null,
      userId: userIdVal?.toString().isNotEmpty == true ? userIdVal.toString() : null,
      date: DateTime.parse(dateVal.toString()),
      odometer: int.parse(odometerVal.toString()),
      cost: double.parse(costVal.toString()),
      index: indexVal == null ? 0 : int.parse(indexVal.toString()),
      createdAt: createdAtVal == null
          ? null
          : DateTime.parse(createdAtVal.toString()).toUtc(),
      updatedAt: updatedAtVal == null
          ? null
          : DateTime.parse(updatedAtVal.toString()).toUtc(),
    );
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
