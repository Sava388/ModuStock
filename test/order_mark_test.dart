import 'package:flutter_test/flutter_test.dart';
import 'package:modustock/models/order_mark.dart';
import 'package:modustock/models/role.dart';

void main() {
  final orderedAt = DateTime.utc(2026, 12, 4, 12);

  test('toJson и fromJson сохраняют данные', () {
    final mark = OrderMark(
      cellId: 'CELL-A01',
      orderedAt: orderedAt,
      orderedBy: Role.purchaser,
    );
    final parsed = OrderMark.fromJson(mark.toJson());
    expect(parsed.toJson(), mark.toJson());
    expect(parsed.orderedBy, Role.purchaser);
  });

  test('неизвестная роль читается как employee', () {
    final parsed = OrderMark.fromJson({
      'cell_id': 'CELL-A01',
      'ordered_at': '2026-12-04T12:00:00Z',
      'ordered_by': 'unknown_role',
    });
    expect(parsed.orderedBy, Role.employee);
  });

  test('copyWith меняет только указанные поля', () {
    final mark = OrderMark(
      cellId: 'CELL-A01',
      orderedAt: orderedAt,
      orderedBy: Role.purchaser,
    );
    final changed = mark.copyWith(cellId: 'CELL-B02');
    expect(changed.cellId, 'CELL-B02');
    expect(changed.orderedBy, Role.purchaser);
  });
}
