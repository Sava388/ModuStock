import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/data_exceptions.dart';
import 'package:modustock/data/validators.dart';
import 'package:modustock/models/cell.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/measurement.dart';
import 'package:modustock/utils/count_text.dart';

void main() {
  final now = DateTime.utc(2026, 12, 19, 12);
  const base = Cell(
    id: 'CELL-A01',
    name: 'Гайки М4',
    material: 'Гайки М4',
    unit: 'шт.',
    minStock: 20,
    tareG: 34,
    unitMassG: 1.8,
  );

  group('Cell.weightErrorG', () {
    test('по умолчанию 0', () {
      expect(base.weightErrorG, 0);
    });

    test('проходит через JSON без потерь', () {
      final cell = base.copyWith(weightErrorG: 0.5);
      final parsed = Cell.fromJson(cell.toJson());
      expect(parsed.weightErrorG, 0.5);
      expect(cell.toJson()['weight_error_g'], 0.5);
    });

    test('если ключа нет в ответе сервера, будет 0', () {
      final json = base.toJson()..remove('weight_error_g');
      expect(Cell.fromJson(json).weightErrorG, 0);
    });

    test('fromJson принимает целое число', () {
      final json = base.toJson()..['weight_error_g'] = 1;
      expect(Cell.fromJson(json).weightErrorG, 1.0);
    });
  });

  group('validateCell и погрешность веса', () {
    test('ноль и положительное значение допустимы', () {
      expect(() => validateCell(base), returnsNormally);
      expect(
        () => validateCell(base.copyWith(weightErrorG: 0.5)),
        returnsNormally,
      );
    });

    test('отрицательное и нечисловое значение отклоняются', () {
      expect(
        () => validateCell(base.copyWith(weightErrorG: -0.1)),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => validateCell(base.copyWith(weightErrorG: double.nan)),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => validateWeightError(double.infinity),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('CellSnapshot с погрешностью', () {
    final measurement = Measurement(
      cellId: 'CELL-A01',
      weightG: 206.8,
      timestamp: now,
    );

    test('с погрешностью показывает «≈ N (±k)» и диапазон', () {
      final snapshot = CellSnapshot.from(
        base.copyWith(weightErrorG: 0.9),
        measurement,
        now,
      );
      expect(snapshot.count, 96);
      expect(snapshot.uncertainty, 1);
      expect(snapshot.countLabel, '≈ 96 (±1)');
      expect(snapshot.countRangeLabel, '95–97');
    });

    test('без погрешности показывает просто число', () {
      final snapshot = CellSnapshot.from(base, measurement, now);
      expect(snapshot.uncertainty, 0);
      expect(snapshot.countLabel, '96');
      expect(snapshot.countRangeLabel, '96');
    });

    test('без измерения погрешность 0', () {
      final snapshot = CellSnapshot.from(
        base.copyWith(weightErrorG: 0.9),
        null,
        now,
      );
      expect(snapshot.uncertainty, 0);
      expect(snapshot.countLabel, '0');
    });
  });

  group('тексты количества', () {
    test('formatCountWithUncertainty', () {
      expect(formatCountWithUncertainty(118, 2), '≈ 118 (±2)');
      expect(formatCountWithUncertainty(118, 0), '118');
      expect(formatCountWithUncertainty(118, -1), '118');
    });

    test('formatCountRange не уходит ниже нуля', () {
      expect(formatCountRange(118, 2), '116–120');
      expect(formatCountRange(1, 3), '0–4');
      expect(formatCountRange(118, 0), '118');
    });
  });
}
