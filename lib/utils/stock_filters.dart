import '../models/cell_snapshot.dart';
import '../models/stock_status.dart';

/// Сортировка списка остатков.
enum StockSort {
  /// Сначала «Пусто», «Мало», «Нет связи», затем «Норма».
  status,

  /// По названию.
  name,

  /// По количеству: сначала те, где меньше всего.
  count,
}

/// Порядок статусов при сортировке: чем меньше число, тем выше в списке.
int statusRank(StockStatus status) => switch (status) {
      StockStatus.empty => 0,
      StockStatus.low => 1,
      StockStatus.offline => 2,
      StockStatus.normal => 3,
    };

/// Фильтрует карточки по поиску (название, материал, код, место) и статусу,
/// затем сортирует. Одинаковые значения упорядочиваются по названию.
List<CellSnapshot> filterAndSortSnapshots(
  List<CellSnapshot> items, {
  String query = '',
  StockStatus? status,
  StockSort sort = StockSort.status,
}) {
  final needle = query.trim().toLowerCase();
  final result = items.where((item) {
    if (status != null && item.status != status) return false;
    if (needle.isEmpty) return true;
    final cell = item.cell;
    return cell.name.toLowerCase().contains(needle) ||
        cell.material.toLowerCase().contains(needle) ||
        cell.id.toLowerCase().contains(needle) ||
        cell.location.toLowerCase().contains(needle);
  }).toList();
  result.sort((a, b) {
    final byName =
        a.cell.name.toLowerCase().compareTo(b.cell.name.toLowerCase());
    switch (sort) {
      case StockSort.status:
        final rank = statusRank(a.status).compareTo(statusRank(b.status));
        return rank != 0 ? rank : byName;
      case StockSort.name:
        return byName;
      case StockSort.count:
        final diff = a.count.compareTo(b.count);
        return diff != 0 ? diff : byName;
    }
  });
  return result;
}

/// Сводка для шапки экрана «Остатки».
class StockSummary {
  const StockSummary({
    required this.total,
    required this.low,
    required this.empty,
    required this.offline,
  });

  final int total;
  final int low;
  final int empty;
  final int offline;
}

StockSummary summarizeSnapshots(List<CellSnapshot> items) {
  int countOf(StockStatus status) =>
      items.where((item) => item.status == status).length;
  return StockSummary(
    total: items.length,
    low: countOf(StockStatus.low),
    empty: countOf(StockStatus.empty),
    offline: countOf(StockStatus.offline),
  );
}
