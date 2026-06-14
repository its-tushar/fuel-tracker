import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'transaction_model.dart';

final ValueNotifier<int> fuelLogsVersion = ValueNotifier<int>(0);

class ApiService {
  SupabaseClient get _client {
    if (!AppConfig.hasSupabaseConfig) {
      throw StateError(
        'Supabase is not configured. Run the app with SUPABASE_URL and '
        'SUPABASE_PUBLISHABLE_KEY dart defines.',
      );
    }

    return Supabase.instance.client;
  }

  String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('User is not signed in.');
    }
    return user.id;
  }

  Future<List<FuelLog>> getFuelLogs() async {
    try {
      final rows = await _client
          .from('fuel_logs')
          .select()
          .eq('user_id', _userId)
          .order('date', ascending: false)
          .order('updated_at', ascending: false) as List<dynamic>?;

      return (rows ?? [])
          .map((row) => FuelLog.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } catch (e) {
      throw Exception('Error loading fuel logs from cloud: $e');
    }
  }

  Future<List<ServiceRecord>> getServiceRecords() async {
    try {
      final rows = await _client
          .from('service_records')
          .select()
          .eq('user_id', _userId)
          .order('date', ascending: false)
          .order('updated_at', ascending: false) as List<dynamic>?;

      return (rows ?? [])
          .map((row) => ServiceRecord.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } catch (e) {
      throw Exception('Error loading service records from cloud: $e');
    }
  }

  Future<bool> addFuelLog(FuelLog log) async {
    try {
      final logToSave = log.copyWith(
        userId: _userId,
        updatedAt: DateTime.now().toUtc(),
      );

      await _client.from('fuel_logs').upsert(logToSave.toSupabaseJson(_userId));
      fuelLogsVersion.value++;
      return true;
    } catch (e) {
      throw Exception('Error saving fuel log: $e');
    }
  }

  Future<bool> updateFuelLog(FuelLog log) async {
    try {
      final logToSave = log.copyWith(
        userId: _userId,
        updatedAt: DateTime.now().toUtc(),
      );

      await _client.from('fuel_logs').upsert(logToSave.toSupabaseJson(_userId));
      fuelLogsVersion.value++;
      return true;
    } catch (e) {
      throw Exception('Error updating fuel log: $e');
    }
  }

  Future<bool> deleteFuelLog(FuelLog log) async {
    try {
      await _client
          .from('fuel_logs')
          .delete()
          .eq('id', log.id)
          .eq('user_id', _userId);
      fuelLogsVersion.value++;
      return true;
    } catch (e) {
      throw Exception('Error deleting fuel log: $e');
    }
  }

  Future<bool> addServiceRecord(ServiceRecord record) async {
    try {
      final recordToSave = record.copyWith(
        userId: _userId,
        updatedAt: DateTime.now().toUtc(),
      );

      await _client
          .from('service_records')
          .upsert(recordToSave.toSupabaseJson(_userId));
      return true;
    } catch (e) {
      throw Exception('Error saving service record: $e');
    }
  }

  Future<bool> updateServiceRecord(ServiceRecord record) async {
    try {
      final recordToSave = record.copyWith(
        userId: _userId,
        updatedAt: DateTime.now().toUtc(),
      );

      await _client
          .from('service_records')
          .upsert(recordToSave.toSupabaseJson(_userId));
      return true;
    } catch (e) {
      throw Exception('Error updating service record: $e');
    }
  }

  Future<bool> deleteServiceRecord(ServiceRecord record) async {
    try {
      await _client
          .from('service_records')
          .delete()
          .eq('id', record.id)
          .eq('user_id', _userId);
      return true;
    } catch (e) {
      throw Exception('Error deleting service record: $e');
    }
  }

  Future<String> exportFuelLogsAsJson({String? customDir}) async {
    try {
      final logs = await getFuelLogs();
      final jsonList = logs.map((log) => log.toJson()).toList();
      final jsonStr = json.encode(jsonList);

      final dirPath =
          customDir ?? p.join(Directory.systemTemp.path, 'fuel_app', 'exports');
      final dir = Directory(dirPath);
      if (!await dir.exists()) await dir.create(recursive: true);

      final fileName = 'fuel_logs_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonStr);
      debugPrint('Exported fuel logs to ${file.path}');
      return file.path;
    } catch (e) {
      throw Exception('Error exporting fuel logs: $e');
    }
  }

  Future<String> exportFuelLogsAsCsv({String? customDir}) async {
    try {
      final logs = await getFuelLogs();
      logs.sort((a, b) {
        final dateCompare = b.date.compareTo(a.date);
        if (dateCompare != 0) return dateCompare;
        return a.odometer.compareTo(b.odometer);
      });

      final buffer = StringBuffer();
      buffer.writeln('Date,Odometer (km),Liters,Cost (₹),Full Tank,Tag');
      for (final log in logs) {
        buffer.writeln(
            '${log.date.toIso8601String()},${log.odometer},${log.liters},${log.cost},${log.isFull},${log.tag ?? ''}');
      }

      final dirPath =
          customDir ?? p.join(Directory.systemTemp.path, 'fuel_app', 'exports');
      final dir = Directory(dirPath);
      if (!await dir.exists()) await dir.create(recursive: true);

      final fileName = 'fuel_logs_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(buffer.toString());
      debugPrint('Exported fuel logs to ${file.path}');
      return file.path;
    } catch (e) {
      throw Exception('Error exporting fuel logs: $e');
    }
  }

  Future<String> exportServiceRecordsAsJson({String? customDir}) async {
    try {
      final records = await getServiceRecords();
      final jsonList = records.map((rec) => rec.toJson()).toList();
      final jsonStr = json.encode(jsonList);

      final dirPath =
          customDir ?? p.join(Directory.systemTemp.path, 'fuel_app', 'exports');
      final dir = Directory(dirPath);
      if (!await dir.exists()) await dir.create(recursive: true);

      final fileName =
          'service_records_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(jsonStr);
      debugPrint('Exported service records to ${file.path}');
      return file.path;
    } catch (e) {
      throw Exception('Error exporting service records: $e');
    }
  }

  Future<String> exportServiceRecordsAsCsv({String? customDir}) async {
    try {
      final records = await getServiceRecords();
      records.sort((a, b) => a.date.compareTo(b.date));

      final buffer = StringBuffer();
      buffer.writeln('Date,Odometer (km),Cost (Rs)');
      for (final record in records) {
        buffer.writeln(
            '${record.date.toIso8601String()},${record.odometer},${record.cost}');
      }

      final dirPath =
          customDir ?? p.join(Directory.systemTemp.path, 'fuel_app', 'exports');
      final dir = Directory(dirPath);
      if (!await dir.exists()) await dir.create(recursive: true);

      final fileName =
          'service_records_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(buffer.toString());
      debugPrint('Exported service records to ${file.path}');
      return file.path;
    } catch (e) {
      throw Exception('Error exporting service records: $e');
    }
  }

  Future<int> importFuelLogsFromCsv(String csvContent) async {
    try {
      final rows = csvContent.split('\n');
      if (rows.isEmpty) throw Exception('CSV file is empty');

      int importedCount = 0;
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i].trim();
        if (row.isEmpty) continue;

        final cells = row.split(',');
        if (cells.length < 4) continue;

        try {
          final log = FuelLog(
            date: DateTime.parse(cells[0].trim()),
            odometer: int.parse(cells[1].trim()),
            liters: double.parse(cells[2].trim()),
            cost: double.parse(cells[3].trim()),
            isFull: cells.length > 4
                ? (cells[4].trim().toLowerCase() == 'true')
                : false,
          );
          await addFuelLog(log);
          importedCount++;
        } catch (e) {
          debugPrint('Error parsing import row $i: $e');
          continue;
        }
      }

      return importedCount;
    } catch (e) {
      throw Exception('Error importing fuel logs: $e');
    }
  }

  Future<int> importServiceRecordsFromCsv(String csvContent) async {
    try {
      final rows = csvContent.split('\n');
      if (rows.isEmpty) throw Exception('CSV file is empty');

      int importedCount = 0;
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i].trim();
        if (row.isEmpty) continue;

        final cells = row.split(',');
        if (cells.length < 3) continue;

        try {
          final record = ServiceRecord(
            date: DateTime.parse(cells[0].trim()),
            odometer: int.parse(cells[1].trim()),
            cost: double.parse(cells[2].trim()),
          );
          await addServiceRecord(record);
          importedCount++;
        } catch (e) {
          debugPrint('Error parsing service import row $i: $e');
          continue;
        }
      }

      return importedCount;
    } catch (e) {
      throw Exception('Error importing service records: $e');
    }
  }
}
