import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/data/demo_data_source.dart';
import 'package:modustock/models/cell_snapshot.dart';
import 'package:modustock/models/event.dart';
import 'package:modustock/models/order_mark.dart';
import 'package:modustock/models/role.dart';
import 'package:modustock/utils/event_text.dart';
import 'package:modustock/utils/format.dart';
import 'package:modustock/utils/purchase_list.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 12);

  group('форматы', () {
    test('formatAgo', () {
      expect(formatAgo(now, now), 'только что');
      expect(
        formatAgo(now.subtract(const Duration(seconds: 25)), now),
        '25 с назад',
      );
      expect(
        formatAgo(now.subtract(const Duration(minutes: 5)), now),
        '5 мин назад',
      );
      expect(
        formatAgo(now.subtract(const Duration(hours: 3)), now),
        '3 ч назад',
      );
      expect(
        formatAgo(now.subtract(const Duration(days: 2)), now),
        '2 дн. назад',
      );
      expect(formatAgo(now.add(const Duration(seconds: 5)), now), 'только что');
    });

    test('formatNumber и formatMass', () {
      expect(formatNumber(206.8), '206,8');
      expect(formatNumber(30.0), '30');
      expect(formatNumber(0.25, digits: 2), '0,25');
      expect(formatMass(1.5), '1,5 г');
    });

    test('parseDecimal принимает запятую и точку', () {
      expect(parseDecimal('2,5'), 2.5);
      expect(parseDecimal(' 2.5 '), 2.5);
      expect(parseDecimal('abc'), isNull);
      expect(parseDecimal(''), isNull);
    });

    test('formatDateTime', () {
      expect(formatDateTime(DateTime(2026, 12, 4, 9, 5)), '04.12 09:05');
    });
  });

  group('тексты событий', () {
    Event event(EventType type, int delta, {Role? actor}) => Event(
          id: '1',
          cellId: 'CELL-001',
          type: type,
          timestamp: now,
          delta: delta,
          countAfter: 7,
          actor: actor,
        );

    test('eventTitle', () {
      expect(eventTitle(event(EventType.manualMark, -3)), 'Отметка: взял 3');
      expect(eventTitle(event(EventType.manualMark, 2)), 'Отметка: положил 2');
      expect(
        eventTitle(event(EventType.autoChange, -4)),
        'По весу убыло: 4',
      );
      expect(
        eventTitle(event(EventType.autoChange, 4)),
        'По весу прибыло: 4',
      );
      expect(
        eventTitle(event(EventType.adminCorrection, -3)),
        'Коррекция администратора (−3)',
      );
      expect(eventTitle(event(EventType.calibration, 0)), 'Калибровка');
    });

    test('eventSource и confirmationText', () {
      expect(eventSource(event(EventType.autoChange, 1)), 'Датчик');
      expect(
        eventSource(event(EventType.manualMark, 1, actor: Role.admin)),
        'Администратор',
      );
      expect(confirmationText(ConfirmationStatus.notApplicable), isNull);
      expect(
        confirmationText(ConfirmationStatus.pending),
        'Ожидает подтверждения весом',
      );
      expect(
        confirmationText(ConfirmationStatus.mismatch),
        'Расхождение с весом',
      );
    });
  });

  group('список закупки', () {
    Future<List<CellSnapshot>> snapshots() async {
      final source = DemoDataSource(clock: () => now, autoTick: false);
      final readings = await source.fetchReadings();
      source.dispose();
      return [
        for (final r in readings) CellSnapshot.from(r.cell, r.measurement, now),
      ];
    }

    test('в список попадают только «Мало» и «Пусто», пустые первыми', () async {
      final lines = buildPurchaseLines(await snapshots(), const []);
      expect([for (final l in lines) l.name], ['Шайбы М5', 'Резисторы']);
      expect(lines[0].recommended, 50);
      expect(lines[1].recommended, 115);
    });

    test('заказанные позиции уходят в конец', () async {
      final marks = [
        OrderMark(
          cellId: 'CELL-005',
          orderedAt: now,
          orderedBy: Role.purchaser,
        ),
      ];
      final lines = buildPurchaseLines(await snapshots(), marks);
      expect([for (final l in lines) l.name], ['Резисторы', 'Шайбы М5']);
      expect(lines.last.ordered, isTrue);
    });

    test('множитель меняет рекомендуемое количество', () async {
      final lines = buildPurchaseLines(
        await snapshots(),
        const [],
        multiplier: 3,
      );
      expect(lines[0].recommended, 75);
    });

    test('текст списка', () async {
      final lines = buildPurchaseLines(await snapshots(), const []);
      final text = buildPurchaseText(lines, now);
      expect(text, contains('Шайбы М5: докупить 50 шт.'));
      expect(text, contains('Резисторы: докупить 115 шт.'));
      expect(buildPurchaseText(const [], now), contains('Докупать нечего.'));
    });
  });
}
