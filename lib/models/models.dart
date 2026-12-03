enum UserRole { employee, master, manager }

enum CellStatus { normal, low, critical }

enum AccountingType { weight, qr, manual }

enum OperationType { taken, added, returned, correction, calibration }

enum PurchasePriority { normal, urgent }

enum PurchaseStatus { needToBuy, ordered, bought }

class StockCell {
  StockCell({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.unit,
    required this.current,
    required this.minimum,
    required this.type,
    required this.updatedAt,
    this.tareWeight,
    this.totalWeight,
    this.unitWeight,
    this.iconCode = 0xe1a0,
  });

  final String id;
  final String name;
  final String category;
  final String location;
  final String unit;
  double current;
  final double minimum;
  final AccountingType type;
  DateTime updatedAt;
  final double? tareWeight;
  double? totalWeight;
  final double? unitWeight;
  final int iconCode;

  CellStatus get status {
    if (current <= 0 || current <= minimum * 0.5) return CellStatus.critical;
    if (current <= minimum) return CellStatus.low;
    return CellStatus.normal;
  }

  int get progressPercent {
    if (minimum <= 0) return 100;
    return ((current / (minimum * 4)) * 100).clamp(0, 100).round();
  }
}

class StockOperation {
  StockOperation({
    required this.id,
    required this.cellId,
    required this.type,
    required this.amount,
    required this.oldValue,
    required this.newValue,
    required this.user,
    required this.source,
    required this.date,
    this.note,
  });

  final String id;
  final String cellId;
  final OperationType type;
  final double amount;
  final double oldValue;
  final double newValue;
  final String user;
  final String source;
  final DateTime date;
  final String? note;
}

class StockNotification {
  StockNotification({
    required this.id,
    required this.cellId,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.kind = CellStatus.low,
  });

  final String id;
  final String cellId;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;
  final CellStatus kind;
}

class PurchaseItem {
  PurchaseItem({
    required this.id,
    required this.cellId,
    required this.material,
    required this.quantity,
    required this.unit,
    required this.addedBy,
    required this.createdAt,
    this.priority = PurchasePriority.normal,
    this.status = PurchaseStatus.needToBuy,
  });

  final String id;
  final String cellId;
  final String material;
  double quantity;
  final String unit;
  final String addedBy;
  final DateTime createdAt;
  PurchasePriority priority;
  PurchaseStatus status;
}

class EquipmentItem {
  EquipmentItem({
    required this.id,
    required this.name,
    required this.daysUntilService,
    required this.requiredMaterials,
    required this.missingMaterials,
  });

  final String id;
  final String name;
  final int daysUntilService;
  final List<String> requiredMaterials;
  final List<String> missingMaterials;
}
