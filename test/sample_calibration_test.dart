import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/utils/calculations.dart';

void main() {
  group('unitMassFromSample', () {
    test('считает (вес образца − тара) / N', () {
      final mass = unitMassFromSample(
        sampleWeight: 55,
        tare: 40,
        sampleCount: 10,
      );
      expect(mass, closeTo(1.5, 1e-9));
    });

    test('дробная масса детали', () {
      final mass = unitMassFromSample(
        sampleWeight: 27.5,
        tare: 25,
        sampleCount: 10,
      );
      expect(mass, closeTo(0.25, 1e-9));
    });

    test('по умолчанию в образце 10 деталей', () {
      expect(defaultCalibrationSampleCount, 10);
    });

    test('N = 0 даёт null', () {
      expect(
        unitMassFromSample(sampleWeight: 55, tare: 40, sampleCount: 0),
        isNull,
      );
    });

    test('отрицательное N даёт null', () {
      expect(
        unitMassFromSample(sampleWeight: 55, tare: 40, sampleCount: -3),
        isNull,
      );
    });

    test('вес образца меньше тары даёт null', () {
      expect(
        unitMassFromSample(sampleWeight: 30, tare: 40, sampleCount: 10),
        isNull,
      );
    });

    test('вес образца равен таре даёт null', () {
      expect(
        unitMassFromSample(sampleWeight: 40, tare: 40, sampleCount: 10),
        isNull,
      );
    });

    test('отрицательный вес или тара дают null', () {
      expect(
        unitMassFromSample(sampleWeight: -5, tare: 0, sampleCount: 10),
        isNull,
      );
      expect(
        unitMassFromSample(sampleWeight: 20, tare: -1, sampleCount: 10),
        isNull,
      );
      expect(
        unitMassFromSample(sampleWeight: -20, tare: -40, sampleCount: 10),
        isNull,
      );
    });

    test('нечисловые значения дают null', () {
      expect(
        unitMassFromSample(
          sampleWeight: double.nan,
          tare: 40,
          sampleCount: 10,
        ),
        isNull,
      );
      expect(
        unitMassFromSample(
          sampleWeight: double.infinity,
          tare: 40,
          sampleCount: 10,
        ),
        isNull,
      );
    });
  });

  group('countUncertainty', () {
    test('делит погрешность веса на массу детали с округлением вверх', () {
      expect(countUncertainty(weightErrorG: 0.5, unitMassG: 0.25), 2);
      expect(countUncertainty(weightErrorG: 1, unitMassG: 0.3), 4);
    });

    test('ошибки дробных чисел не увеличивают результат', () {
      expect(countUncertainty(weightErrorG: 0.1 + 0.2, unitMassG: 0.1), 3);
    });

    test('любая положительная погрешность даёт не меньше 1', () {
      expect(countUncertainty(weightErrorG: 0.05, unitMassG: 1.5), 1);
      expect(countUncertainty(weightErrorG: 1e-12, unitMassG: 1.5), 1);
    });

    test('без погрешности или массы детали результат 0', () {
      expect(countUncertainty(weightErrorG: 0, unitMassG: 1.5), 0);
      expect(countUncertainty(weightErrorG: -1, unitMassG: 1.5), 0);
      expect(countUncertainty(weightErrorG: 0.5, unitMassG: 0), 0);
      expect(countUncertainty(weightErrorG: 0.5, unitMassG: -2), 0);
      expect(countUncertainty(weightErrorG: double.nan, unitMassG: 1), 0);
    });
  });
}
