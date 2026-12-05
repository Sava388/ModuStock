import '../models/cell_snapshot.dart';
import '../models/order_mark.dart';
import '../models/stock_status.dart';
import 'calculations.dart';
import 'format.dart';
import 'stock_filters.dart';

/// Строка списка закупки.
class PurchaseLine {
  const PurchaseLine({
    required this.cellId,
    required this.name,
    required this.unit,
    required this.count,
    required this.minStock,
    required this.recommended,
    required this.status,
    this.orderMark,
  });

  final String cellId;
  final String name;
  final String unit;
  final int count;
  final int minStock;

  /// Рекомендуемое количество к закупке.
  final int recommended;
  final StockStatus status;
  final OrderMark? orderMark;

  bool get ordered => orderMark != null;
}

/// Позиции со статусом «Мало» и «Пусто». Сначала не заказанные, затем по
/// статусу и названию.
List<PurchaseLine> buildPurchaseLines(
  List<CellSnapshot> snapshots,
  List<OrderMark> marks, {
  double multiplier = defaultPurchaseMultiplier,
}) {
  final byCell = {for (final mark in marks) mark.cellId: mark};
  final lines = <PurchaseLine>[
    for (final s in snapshots)
      if (s.status == StockStatus.low || s.status == StockStatus.empty)
        PurchaseLine(
          cellId: s.cell.id,
          name: s.cell.name,
          unit: s.cell.unit,
          count: s.count,
          minStock: s.cell.minStock,
          recommended: recommendedPurchaseQty(
            count: s.count,
            minStock: s.cell.minStock,
            multiplier: multiplier,
          ),
          status: s.status,
          orderMark: byCell[s.cell.id],
        ),
  ];
  lines.sort((a, b) {
    if (a.ordered != b.ordered) return a.ordered ? 1 : -1;
    final rank = statusRank(a.status).compareTo(statusRank(b.status));
    if (rank != 0) return rank;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return lines;
}

/// Текст списка закупки для отправки или копирования.
String buildPurchaseText(List<PurchaseLine> lines, DateTime now) {
  final buffer = StringBuffer()
    ..writeln('Список закупки ModuStock, ${formatDateTime(now)}');
  if (lines.isEmpty) {
    buffer.writeln('Докупать нечего.');
    return buffer.toString().trimRight();
  }
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final mark = line.ordered ? ', заказано' : '';
    buffer.writeln(
      '${i + 1}. ${line.name}: докупить ${line.recommended} ${line.unit} '
      '(сейчас ${line.count}, минимум ${line.minStock})$mark',
    );
  }
  buffer.writeln('Количество рассчитано по формуле, это ориентир.');
  return buffer.toString().trimRight();
}
