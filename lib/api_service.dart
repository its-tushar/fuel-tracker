import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'transaction_model.dart';

/// Result of a CSV import: how many rows were saved, and why any others
/// were skipped -- so the UI can tell the user something more useful than
/// a blanket "Imported N rows" regardless of what actually happened.
class CsvImportResult {
  final int imported;
  final List<String> skipReasons;
  final bool stoppedEarly;

  const CsvImportResult({
    required this.imported,
    required this.skipReasons,
    this.stoppedEarly = false,
  });

  int get skipped => skipReasons.length;
}

final ValueNotifier<int> fuelLogsVersion = ValueNotifier<int>(0);
final ValueNotifier<int> serviceRecordsVersion = ValueNotifier<int>(0);

const _networkTimeout = Duration(seconds: 15);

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
          .order('updated_at', ascending: false)
          .timeout(_networkTimeout) as List<dynamic>?;

      final logs = <FuelLog>[];
      for (final row in rows ?? []) {
        try {
          logs.add(FuelLog.fromJson(Map<String, dynamic>.from(row)));
        } catch (e) {
          debugPrint('Skipping malformed fuel_logs row: $e');
        }
      }
      return logs;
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
          .order('updated_at', ascending: false)
          .timeout(_networkTimeout) as List<dynamic>?;

      final records = <ServiceRecord>[];
      for (final row in rows ?? []) {
        try {
          records.add(ServiceRecord.fromJson(Map<String, dynamic>.from(row)));
        } catch (e) {
          debugPrint('Skipping malformed service_records row: $e');
        }
      }
      return records;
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

      await _client
          .from('fuel_logs')
          .upsert(logToSave.toSupabaseJson(_userId))
          .timeout(_networkTimeout);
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

      await _client
          .from('fuel_logs')
          .upsert(logToSave.toSupabaseJson(_userId))
          .timeout(_networkTimeout);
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
          .eq('user_id', _userId)
          .timeout(_networkTimeout);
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
          .upsert(recordToSave.toSupabaseJson(_userId))
          .timeout(_networkTimeout);
      serviceRecordsVersion.value++;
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
          .upsert(recordToSave.toSupabaseJson(_userId))
          .timeout(_networkTimeout);
      serviceRecordsVersion.value++;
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
          .eq('user_id', _userId)
          .timeout(_networkTimeout);
      serviceRecordsVersion.value++;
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

  Future<CsvImportResult> importFuelLogsFromCsv(String csvContent) async {
    final rows = const CsvToListConverter(eol: '\n').convert(csvContent);
    if (rows.isEmpty) throw Exception('CSV file is empty');

    // Guard against re-importing rows that are already saved (same file
    // imported twice, or a retry after a partial failure).
    final existingKeys = (await getFuelLogs())
        .map((log) => '${log.date.toIso8601String()}|${log.odometer}')
        .toSet();

    int imported = 0;
    final skipReasons = <String>[];
    bool stoppedEarly = false;

    for (int i = 1; i < rows.length; i++) {
      final cells = rows[i];
      if (cells.isEmpty || (cells.length == 1 && cells[0].toString().trim().isEmpty)) {
        continue;
      }
      if (cells.length < 4) {
        skipReasons.add('Row ${i + 1}: expected at least 4 columns, found ${cells.length}');
        continue;
      }

      FuelLog log;
      try {
        final date = DateTime.parse(cells[0].toString().trim());
        final odometer = int.parse(cells[1].toString().trim());
        final liters = double.parse(cells[2].toString().trim());
        final cost = double.parse(cells[3].toString().trim());
        if (odometer < 0 || liters <= 0 || cost < 0) {
          skipReasons.add('Row ${i + 1}: odometer must be >= 0, liters > 0, cost >= 0');
          continue;
        }
        final key = '${date.toIso8601String()}|$odometer';
        if (existingKeys.contains(key)) {
          skipReasons.add('Row ${i + 1}: duplicate of an existing log (same date & odometer), skipped');
          continue;
        }
        existingKeys.add(key);
        log = FuelLog(
          date: date,
          odometer: odometer,
          liters: liters,
          cost: cost,
          isFull: cells.length > 4
              ? (cells[4].toString().trim().toLowerCase() == 'true')
              : false,
          tag: cells.length > 5 && cells[5].toString().trim().isNotEmpty
              ? cells[5].toString().trim()
              : null,
        );
      } catch (e) {
        skipReasons.add('Row ${i + 1}: could not parse -- $e');
        continue;
      }

      try {
        await addFuelLog(log);
        imported++;
      } catch (e) {
        // Distinguish an upload/network failure from a bad row: stop
        // instead of silently marking every remaining row as skipped.
        skipReasons.add('Row ${i + 1}: upload failed -- $e');
        stoppedEarly = true;
        break;
      }
    }

    return CsvImportResult(imported: imported, skipReasons: skipReasons, stoppedEarly: stoppedEarly);
  }

  Future<CsvImportResult> importServiceRecordsFromCsv(String csvContent) async {
    final rows = const CsvToListConverter(eol: '\n').convert(csvContent);
    if (rows.isEmpty) throw Exception('CSV file is empty');

    final existingKeys = (await getServiceRecords())
        .map((record) => '${record.date.toIso8601String()}|${record.odometer}')
        .toSet();

    int imported = 0;
    final skipReasons = <String>[];
    bool stoppedEarly = false;

    for (int i = 1; i < rows.length; i++) {
      final cells = rows[i];
      if (cells.isEmpty || (cells.length == 1 && cells[0].toString().trim().isEmpty)) {
        continue;
      }
      if (cells.length < 3) {
        skipReasons.add('Row ${i + 1}: expected at least 3 columns, found ${cells.length}');
        continue;
      }

      ServiceRecord record;
      try {
        final date = DateTime.parse(cells[0].toString().trim());
        final odometer = int.parse(cells[1].toString().trim());
        final cost = double.parse(cells[2].toString().trim());
        if (odometer < 0 || cost < 0) {
          skipReasons.add('Row ${i + 1}: odometer and cost must not be negative');
          continue;
        }
        final key = '${date.toIso8601String()}|$odometer';
        if (existingKeys.contains(key)) {
          skipReasons.add('Row ${i + 1}: duplicate of an existing record (same date & odometer), skipped');
          continue;
        }
        existingKeys.add(key);
        record = ServiceRecord(date: date, odometer: odometer, cost: cost);
      } catch (e) {
        skipReasons.add('Row ${i + 1}: could not parse -- $e');
        continue;
      }

      try {
        await addServiceRecord(record);
        imported++;
      } catch (e) {
        skipReasons.add('Row ${i + 1}: upload failed -- $e');
        stoppedEarly = true;
        break;
      }
    }

    return CsvImportResult(imported: imported, skipReasons: skipReasons, stoppedEarly: stoppedEarly);
  }
}
