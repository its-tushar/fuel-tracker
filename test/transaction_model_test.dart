import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker/transaction_model.dart';

void main() {
  group('FuelLog', () {
    final row = {
      'id': 'abc-123',
      'user_id': 'user-1',
      'date': '2026-01-15T00:00:00.000Z',
      'odometer': 12345,
      'liters': 35.7,
      'cost': 4300.0,
      'is_full': true,
      'tag': 'Premium',
      'sort_index': 2,
      'created_at': '2026-01-15T00:00:00.000Z',
      'updated_at': '2026-01-15T00:00:00.000Z',
    };

    test('fromJson parses a full Supabase row', () {
      final log = FuelLog.fromJson(row);
      expect(log.id, 'abc-123');
      expect(log.userId, 'user-1');
      expect(log.odometer, 12345);
      expect(log.liters, 35.7);
      expect(log.cost, 4300.0);
      expect(log.isFull, true);
      expect(log.tag, 'Premium');
      expect(log.index, 2);
    });

    test('fromJson defaults sort_index to 0 when absent', () {
      final withoutIndex = Map<String, dynamic>.from(row)..remove('sort_index');
      final log = FuelLog.fromJson(withoutIndex);
      expect(log.index, 0);
    });

    test('fromJson treats an empty tag as null', () {
      final withEmptyTag = Map<String, dynamic>.from(row)..['tag'] = '';
      final log = FuelLog.fromJson(withEmptyTag);
      expect(log.tag, isNull);
    });

    test('fromJson throws a clear error when a required field is missing', () {
      final missingCost = Map<String, dynamic>.from(row)..remove('cost');
      expect(() => FuelLog.fromJson(missingCost), throwsFormatException);
    });

    test('toSupabaseJson round-trips through fromJson', () {
      final log = FuelLog.fromJson(row);
      final roundTripped = FuelLog.fromJson(log.toSupabaseJson('user-1'));
      expect(roundTripped.odometer, log.odometer);
      expect(roundTripped.liters, log.liters);
      expect(roundTripped.cost, log.cost);
      expect(roundTripped.tag, log.tag);
    });

    test('copyWith(index:) only changes the index, preserving id', () {
      final log = FuelLog.fromJson(row);
      final reindexed = log.copyWith(index: 9);
      expect(reindexed.id, log.id);
      expect(reindexed.odometer, log.odometer);
      expect(reindexed.liters, log.liters);
      expect(reindexed.cost, log.cost);
      expect(reindexed.index, 9);
    });
  });

  group('ServiceRecord', () {
    final row = {
      'id': 'svc-1',
      'user_id': 'user-1',
      'date': '2026-02-01T00:00:00.000Z',
      'odometer': 20000,
      'cost': 1500.0,
      'sort_index': 1,
      'created_at': '2026-02-01T00:00:00.000Z',
      'updated_at': '2026-02-01T00:00:00.000Z',
    };

    test('fromJson parses a full Supabase row', () {
      final record = ServiceRecord.fromJson(row);
      expect(record.id, 'svc-1');
      expect(record.odometer, 20000);
      expect(record.cost, 1500.0);
      expect(record.index, 1);
    });

    test('fromJson throws a clear error when a required field is missing', () {
      final missingOdometer = Map<String, dynamic>.from(row)..remove('odometer');
      expect(() => ServiceRecord.fromJson(missingOdometer), throwsFormatException);
    });
  });
}
