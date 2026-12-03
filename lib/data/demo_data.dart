import '../models/models.dart';

class DemoData {
  static final now = DateTime.now();

  static List<StockCell> cells() => [
        StockCell(
          id: 'CELL-A01',
          name: 'Гайки М4',
          category: 'Крепёж',
          location: 'Верстак №2',
          unit: 'шт.',
          current: 96,
          minimum: 20,
          type: AccountingType.weight,
          updatedAt: now.subtract(const Duration(minutes: 2)),
          tareWeight: 34,
          totalWeight: 206.8,
          unitWeight: 1.8,
          iconCode: 0xe869,
        ),
        StockCell(
          id: 'CELL-B04',
          name: 'Сопла 0.4 мм',
          category: 'Сопла',
          location: 'Принтер №1',
          unit: 'шт.',
          current: 4,
          minimum: 5,
          type: AccountingType.qr,
          updatedAt: now.subtract(const Duration(minutes: 18)),
          iconCode: 0xf04b6,
        ),
        StockCell(
          id: 'CELL-C12',
          name: 'Филамент PLA',
          category: 'Филамент',
          location: 'Стеллаж A',
          unit: 'г',
          current: 120,
          minimum: 300,
          type: AccountingType.weight,
          updatedAt: now.subtract(const Duration(hours: 1)),
          tareWeight: 210,
          totalWeight: 330,
          unitWeight: 1,
          iconCode: 0xe1a0,
        ),
        StockCell(
          id: 'CELL-D03',
          name: 'Перчатки',
          category: 'Защита',
          location: 'Шкаф №1',
          unit: 'пар',
          current: 18,
          minimum: 5,
          type: AccountingType.manual,
          updatedAt: now.subtract(const Duration(hours: 3)),
          iconCode: 0xf0586,
        ),
        StockCell(
          id: 'CELL-A08',
          name: 'Болты М5',
          category: 'Крепёж',
          location: 'Верстак №2',
          unit: 'шт.',
          current: 42,
          minimum: 15,
          type: AccountingType.weight,
          updatedAt: now.subtract(const Duration(minutes: 7)),
          tareWeight: 30,
          totalWeight: 156,
          unitWeight: 3,
          iconCode: 0xe869,
        ),
        StockCell(
          id: 'CELL-E02',
          name: 'Изопропиловый спирт',
          category: 'Химия',
          location: 'Шкаф №2',
          unit: 'мл',
          current: 650,
          minimum: 200,
          type: AccountingType.manual,
          updatedAt: now.subtract(const Duration(days: 1)),
          iconCode: 0xf05a5,
        ),
      ];

  static List<StockOperation> operations() => [
        StockOperation(
          id: 'OP-1', cellId: 'CELL-A01', type: OperationType.taken,
          amount: -8, oldValue: 104, newValue: 96, user: 'Автоматически',
          source: 'Весовой датчик', date: now.subtract(const Duration(minutes: 2)),
          note: 'Изменение подтверждено системой',
        ),
        StockOperation(
          id: 'OP-2', cellId: 'CELL-A01', type: OperationType.added,
          amount: 50, oldValue: 54, newValue: 104, user: 'Иванов И.',
          source: 'Ручной ввод', date: now.subtract(const Duration(days: 1, hours: 2)),
        ),
        StockOperation(
          id: 'OP-3', cellId: 'CELL-A01', type: OperationType.calibration,
          amount: 0, oldValue: 54, newValue: 54, user: 'Петров А.',
          source: 'Калибровка', date: now.subtract(const Duration(days: 2)),
          note: 'Тара 34 г · единица 1.8 г',
        ),
        StockOperation(
          id: 'OP-4', cellId: 'CELL-B04', type: OperationType.taken,
          amount: -1, oldValue: 5, newValue: 4, user: 'Иванов И.',
          source: 'QR', date: now.subtract(const Duration(minutes: 18)),
        ),
        StockOperation(
          id: 'OP-5', cellId: 'CELL-C12', type: OperationType.taken,
          amount: -84, oldValue: 204, newValue: 120, user: 'Автоматически',
          source: 'Весовой датчик', date: now.subtract(const Duration(hours: 1)),
        ),
      ];

  static List<StockNotification> notifications() => [
        StockNotification(
          id: 'N-1', cellId: 'CELL-C12', title: 'Филамент PLA критически заканчивается',
          message: 'Осталось 120 г при минимуме 300 г.',
          createdAt: now.subtract(const Duration(minutes: 12)), kind: CellStatus.critical,
        ),
        StockNotification(
          id: 'N-2', cellId: 'CELL-B04', title: 'Сопла 0.4 мм заканчиваются',
          message: 'Осталось 4 шт. при минимуме 5 шт.',
          createdAt: now.subtract(const Duration(minutes: 18)), kind: CellStatus.low,
        ),
        StockNotification(
          id: 'N-3', cellId: 'CELL-A08', title: 'Проверьте изменение веса',
          message: 'Зафиксирован резкий скачок. Возможно, ячейку переместили.',
          createdAt: now.subtract(const Duration(hours: 2)), kind: CellStatus.low,
        ),
      ];

  static List<PurchaseItem> purchases() => [
        PurchaseItem(
          id: 'P-1', cellId: 'CELL-B04', material: 'Сопла 0.4 мм', quantity: 10,
          unit: 'шт.', addedBy: 'Иванов И.', createdAt: now.subtract(const Duration(hours: 2)),
          priority: PurchasePriority.urgent,
        ),
        PurchaseItem(
          id: 'P-2', cellId: 'CELL-A01', material: 'Гайки М4', quantity: 50,
          unit: 'шт.', addedBy: 'Петров А.', createdAt: now.subtract(const Duration(days: 1)),
          status: PurchaseStatus.ordered,
        ),
        PurchaseItem(
          id: 'P-3', cellId: 'CELL-C12', material: 'Филамент PLA', quantity: 1,
          unit: 'кг', addedBy: 'Сидоров М.', createdAt: now.subtract(const Duration(days: 2)),
          status: PurchaseStatus.bought,
        ),
      ];

  static List<EquipmentItem> equipment() => [
        EquipmentItem(
          id: 'EQ-1', name: '3D-принтер №1', daysUntilService: 12,
          requiredMaterials: ['Сопло 0.4 мм', 'Смазка'], missingMaterials: [],
        ),
        EquipmentItem(
          id: 'EQ-2', name: '3D-принтер №2', daysUntilService: 3,
          requiredMaterials: ['Сопло 0.4 мм'], missingMaterials: ['Сопло 0.4 мм'],
        ),
        EquipmentItem(
          id: 'EQ-3', name: 'Паяльная станция', daysUntilService: 28,
          requiredMaterials: ['Припой', 'Губка'], missingMaterials: [],
        ),
      ];
}
