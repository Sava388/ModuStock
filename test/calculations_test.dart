import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/models/event.dart';
import 'package:modustock/models/stock_status.dart';
import 'package:modustock/utils/calculations.dart';

void main() {
  final now = DateTime(2026, 12, 4, 12);

  group('calculateCount', () {
    test('считает количество по формуле на демо-значениях', () {
      expect(calculateCount(weight: 206.8, tare: 34, unitMass: 1.8), 96);
      expect(calculateCount(weight: 156, tare: 30, unitMass: 3), 42);
      expect(calculateCount(weight: 330, tare: 210, unitMass: 1), 120);
    });

    test('не уходит в минус, если масса меньше тары', () {
      expect(calculateCount(weight: 20, tare: 34, unitMass: 1.8), 0);
    });

    test('возвращает 0 при нулевой или отрицательной массе детали', () {
      expect(calculateCount(weight: 100, tare: 10, unitMass: 0), 0);
      expect(calculateCount(weight: 100, tare: 10, unitMass: -1), 0);
    });

    test('округляет к ближайшему целому', () {
      expect(calculateCount(weight: 100.4, tare: 0, unitMass: 1), 100);
      expect(calculateCount(weight: 100.6, tare: 0, unitMass: 1), 101);
      expect(calculateCount(weight: 3.5, tare: 0, unitMass: 1), 4);
    });
  });

  group('calculateStatus', () {
    DateTime ago(int seconds) => now.subtract(Duration(seconds: seconds));

    test('Норма, если количество больше минимального запаса', () {
      expect(
        calculateStatus(
          count: 21,
          minStock: 20,
          lastMeasurementAt: ago(5),
          now: now,
        ),
        StockStatus.normal,
      );
    });

    test('Мало, если количество равно минимальному запасу', () {
      expect(
        calculateStatus(
          count: 20,
          minStock: 20,
          lastMeasurementAt: ago(5),
          now: now,
        ),
        StockStatus.low,
      );
    });

    test('Пусто при нулевом количестве', () {
      expect(
        calculateStatus(
          count: 0,
          minStock: 20,
          lastMeasurementAt: ago(5),
          now: now,
        ),
        StockStatus.empty,
      );
    });

    test('Нет связи, если данных больше 30 секунд', () {
      expect(
        calculateStatus(
          count: 50,
          minStock: 20,
          lastMeasurementAt: ago(31),
          now: now,
        ),
        StockStatus.offline,
      );
    });

    test('ровно 30 секунд ещё не обрыв связи', () {
      expect(
        calculateStatus(
          count: 50,
          minStock: 20,
          lastMeasurementAt: ago(30),
          now: now,
        ),
        StockStatus.normal,
      );
    });

    test('без измерений это Нет связи', () {
      expect(
        calculateStatus(
          count: 0,
          minStock: 20,
          lastMeasurementAt: null,
          now: now,
        ),
        StockStatus.offline,
      );
    });

    test('Нет связи важнее статуса Пусто', () {
      expect(
        calculateStatus(
          count: 0,
          minStock: 20,
          lastMeasurementAt: ago(60),
          now: now,
        ),
        StockStatus.offline,
      );
    });

    test('при нулевом минимуме любое количество больше нуля это Норма', () {
      expect(
        calculateStatus(
          count: 1,
          minStock: 0,
          lastMeasurementAt: ago(5),
          now: now,
        ),
        StockStatus.normal,
      );
    });
  });

  group('calculateProgress', () {
    test('считает долю от тройного минимального запаса', () {
      expect(calculateProgress(count: 15, minStock: 10), closeTo(0.5, 1e-9));
      expect(calculateProgress(count: 30, minStock: 10), 1.0);
    });

    test('ограничивает диапазон 0..1', () {
      expect(calculateProgress(count: 100, minStock: 10), 1.0);
      expect(calculateProgress(count: 0, minStock: 10), 0.0);
    });

    test('без минимального запаса: 1, если детали есть, иначе 0', () {
      expect(calculateProgress(count: 5, minStock: 0), 1.0);
      expect(calculateProgress(count: 0, minStock: 0), 0.0);
    });
  });

  group('recommendedPurchaseQty', () {
    test('до удвоенного минимального запаса', () {
      expect(recommendedPurchaseQty(count: 3, minStock: 10), 17);
    });

    test('не бывает отрицательным', () {
      expect(recommendedPurchaseQty(count: 25, minStock: 10), 0);
    });

    test('учитывает множитель из настроек', () {
      expect(
        recommendedPurchaseQty(count: 3, minStock: 10, multiplier: 3),
        27,
      );
      expect(
        recommendedPurchaseQty(count: 0, minStock: 5, multiplier: 1.5),
        8,
      );
    });
  });

  group('resolveManualMark', () {
    test('подтверждено, если изменение совпало с отметкой', () {
      expect(
        resolveManualMark(markDelta: -5, countBefore: 50, countAfter: 45),
        ConfirmationStatus.confirmed,
      );
    });

    test('расхождение, если количество не изменилось', () {
      expect(
        resolveManualMark(markDelta: -5, countBefore: 50, countAfter: 50),
        ConfirmationStatus.mismatch,
      );
    });

    test('расхождение, если изменение другое', () {
      expect(
        resolveManualMark(markDelta: 3, countBefore: 10, countAfter: 12),
        ConfirmationStatus.mismatch,
      );
    });
  });

  group('isVeryLightPart', () {
    test('лёгкие детали получают предупреждение', () {
      expect(isVeryLightPart(0.3), isTrue);
      expect(isVeryLightPart(0.5), isTrue);
    });

    test('обычные детали не получают предупреждение', () {
      expect(isVeryLightPart(1.0), isFalse);
      expect(isVeryLightPart(3), isFalse);
      expect(isVeryLightPart(0), isFalse);
    });
  });
}
