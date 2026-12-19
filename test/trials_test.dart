import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/models/trial_record.dart';
import 'package:modustock/utils/trial_csv.dart';

TrialRecord _record({
  int real = 100,
  int calc = 98,
  int uncertainty = 2,
  String name = 'Винты М3',
}) {
  return TrialRecord(
    timestamp: DateTime(2026, 12, 19, 19, 5, 3),
    cellId: 'CELL-001',
    cellName: name,
    realCount: real,
    calculatedCount: calc,
    weightG: 187,
    tareG: 40,
    unitMassG: 1.5,
    uncertainty: uncertainty,
  );
}

void main() {
  group('TrialRecord', () {
    test('ошибка и процент считаются от реального количества', () {
      final record = _record(real: 100, calc: 98);
      expect(record.error, -2);
      expect(record.absError, 2);
      expect(record.errorPercent, closeTo(-2.0, 1e-9));
    });

    test('при реальном количестве 0 процент не считается', () {
      expect(_record(real: 0, calc: 3).errorPercent, isNull);
    });

    test('попадание в пределы погрешности', () {
      expect(_record(real: 100, calc: 98, uncertainty: 2).withinUncertainty, isTrue);
      expect(_record(real: 100, calc: 97, uncertainty: 2).withinUncertainty, isFalse);
      expect(_record(real: 100, calc: 100, uncertainty: 0).withinUncertainty, isTrue);
    });
  });

  group('trialsToCsv', () {
    test('заголовок и строка с десятичной запятой', () {
      final lines = trialsToCsv([_record()]).split('\r\n');
      expect(lines.first, trialCsvHeader.join(';'));
      expect(trialCsvHeader.length, 13);
      expect(
        lines[1],
        '1;2026-12-19 19:05:03;CELL-001;Винты М3;100;98;-2;-2,0;187,00;40,00;1,500;2;да',
      );
      expect(lines.last, '');
    });

    test('номера идут по порядку списка', () {
      final lines = trialsToCsv([_record(), _record(real: 50, calc: 50)])
          .split('\r\n');
      expect(lines[1].startsWith('1;'), isTrue);
      expect(lines[2].startsWith('2;'), isTrue);
    });

    test('название с разделителем и кавычкой экранируется', () {
      final csv = trialsToCsv([_record(name: 'A;B"C')]);
      expect(csv.contains('"A;B""C"'), isTrue);
    });

    test('пустой процент при реальном количестве 0', () {
      final row = trialsToCsv([_record(real: 0, calc: 3, uncertainty: 0)])
          .split('\r\n')[1]
          .split(';');
      expect(row.length, 13);
      expect(row[7], '');
      expect(row[12], 'нет');
    });

    test('без записей только заголовок', () {
      expect(trialsToCsv([]), '${trialCsvHeader.join(';')}\r\n');
    });
  });

  group('trialStats', () {
    test('средняя и максимальная ошибка, точные совпадения', () {
      final stats = trialStats([
        _record(real: 10, calc: 12),
        _record(real: 10, calc: 9),
        _record(real: 10, calc: 10),
      ]);
      expect(stats.count, 3);
      expect(stats.meanAbsError, closeTo(1.0, 1e-9));
      expect(stats.maxAbsError, 2);
      expect(stats.exactCount, 1);
      expect(stats.meanAbsPercent, closeTo(10.0, 1e-9));
    });

    test('пустой список даёт нули', () {
      final stats = trialStats([]);
      expect(stats.count, 0);
      expect(stats.meanAbsError, 0);
      expect(stats.meanAbsPercent, isNull);
    });
  });
}
