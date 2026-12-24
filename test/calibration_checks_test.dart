import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/utils/calibration_checks.dart';

void main() {
  group('isLowSampleCount', () {
    test('малое число деталей', () {
      expect(isLowSampleCount(2), isTrue);
      expect(isLowSampleCount(minReliableSampleCount - 1), isTrue);
    });

    test('достаточное число и недопустимые значения', () {
      expect(isLowSampleCount(minReliableSampleCount), isFalse);
      expect(isLowSampleCount(10), isFalse);
      expect(isLowSampleCount(0), isFalse);
      expect(isLowSampleCount(-1), isFalse);
    });
  });

  group('refineUnitMass', () {
    test('взвешенное среднее', () {
      final mass = refineUnitMass(
        currentMassG: 2.0,
        currentWeight: 10,
        sampleMassG: 2.2,
        sampleCount: 10,
      );
      expect(mass, closeTo(2.1, 1e-9));
    });

    test('больший образец влияет сильнее', () {
      final mass = refineUnitMass(
        currentMassG: 2.0,
        currentWeight: 10,
        sampleMassG: 3.0,
        sampleCount: 30,
      );
      expect(mass, closeTo(2.75, 1e-9));
    });

    test('без накопленной массы берётся новый образец', () {
      expect(
        refineUnitMass(
          currentMassG: 0,
          currentWeight: 0,
          sampleMassG: 1.5,
          sampleCount: 10,
        ),
        1.5,
      );
      expect(
        refineUnitMass(
          currentMassG: 2.0,
          currentWeight: 0,
          sampleMassG: 1.5,
          sampleCount: 10,
        ),
        1.5,
      );
    });

    test('непригодный образец даёт null', () {
      expect(
        refineUnitMass(
          currentMassG: 2.0,
          currentWeight: 10,
          sampleMassG: 0,
          sampleCount: 10,
        ),
        isNull,
      );
      expect(
        refineUnitMass(
          currentMassG: 2.0,
          currentWeight: 10,
          sampleMassG: 2.0,
          sampleCount: 0,
        ),
        isNull,
      );
      expect(
        refineUnitMass(
          currentMassG: 2.0,
          currentWeight: 10,
          sampleMassG: double.nan,
          sampleCount: 5,
        ),
        isNull,
      );
    });
  });

  group('isSampleMassPlausible', () {
    test('близкая масса подходит', () {
      expect(
        isSampleMassPlausible(currentMassG: 1.0, sampleMassG: 1.1),
        isTrue,
      );
    });

    test('сильно отличающаяся масса — не та деталь', () {
      expect(
        isSampleMassPlausible(currentMassG: 1.0, sampleMassG: 1.5),
        isFalse,
      );
      expect(
        isSampleMassPlausible(currentMassG: 1.0, sampleMassG: 0.5),
        isFalse,
      );
    });

    test('нет сохранённой массы — проверять не с чем', () {
      expect(
        isSampleMassPlausible(currentMassG: 0, sampleMassG: 5),
        isTrue,
      );
    });

    test('непригодная масса образца', () {
      expect(
        isSampleMassPlausible(currentMassG: 1.0, sampleMassG: 0),
        isFalse,
      );
    });
  });

  group('isTrayRemoved', () {
    test('вес сильно ниже тары', () {
      expect(isTrayRemoved(weightG: 30, tareG: 40), isTrue);
      expect(isTrayRemoved(weightG: 0, tareG: 40), isTrue);
    });

    test('вес около тары или выше', () {
      expect(isTrayRemoved(weightG: 39, tareG: 40), isFalse);
      expect(isTrayRemoved(weightG: 40, tareG: 40), isFalse);
      expect(isTrayRemoved(weightG: 55, tareG: 40), isFalse);
    });

    test('большая погрешность расширяет допуск', () {
      expect(isTrayRemoved(weightG: 36, tareG: 40), isTrue);
      expect(
        isTrayRemoved(weightG: 36, tareG: 40, weightErrorG: 8),
        isFalse,
      );
      expect(
        isTrayRemoved(weightG: 20, tareG: 40, weightErrorG: 8),
        isTrue,
      );
    });

    test('тара неизвестна', () {
      expect(isTrayRemoved(weightG: 0, tareG: 0), isFalse);
    });
  });

  group('isNearMinStock', () {
    test('нижняя граница диапазона достигает запаса', () {
      expect(isNearMinStock(count: 12, uncertainty: 2, minStock: 10), isTrue);
    });

    test('далеко от запаса', () {
      expect(isNearMinStock(count: 13, uncertainty: 2, minStock: 10), isFalse);
    });

    test('количество уже не больше запаса', () {
      expect(isNearMinStock(count: 10, uncertainty: 2, minStock: 10), isFalse);
    });

    test('погрешность или запас не заданы', () {
      expect(isNearMinStock(count: 11, uncertainty: 0, minStock: 10), isFalse);
      expect(isNearMinStock(count: 11, uncertainty: 2, minStock: 0), isFalse);
    });
  });
}
