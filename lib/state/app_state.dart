import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../data/demo_data.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState()
      : cells = DemoData.cells(),
        operations = DemoData.operations(),
        notifications = DemoData.notifications(),
        purchases = DemoData.purchases(),
        equipment = DemoData.equipment();

  final List<StockCell> cells;
  final List<StockOperation> operations;
  final List<StockNotification> notifications;
  final List<PurchaseItem> purchases;
  final List<EquipmentItem> equipment;

  String userName = '';
  UserRole role = UserRole.master;
  bool isLoggedIn = false;
  bool notificationsEnabled = true;
  bool simulateSensor = true;
  String selectedCategory = 'Все';
  String selectedLocation = 'Все';
  CellStatus? selectedStatus;
  String searchQuery = '';
  Timer? _timer;

  int get normalCount => cells.where((c) => c.status == CellStatus.normal).length;
  int get lowCount => cells.where((c) => c.status == CellStatus.low).length;
  int get criticalCount => cells.where((c) => c.status == CellStatus.critical).length;
  int get unreadNotifications => notifications.where((n) => !n.isRead).length;

  List<String> get categories => ['Все', ...{for (final c in cells) c.category}];
  List<String> get locations => ['Все', ...{for (final c in cells) c.location}];

  List<StockCell> get filteredCells {
    final query = searchQuery.trim().toLowerCase();
    return cells.where((cell) {
      final matchesQuery = query.isEmpty ||
          cell.name.toLowerCase().contains(query) ||
          cell.id.toLowerCase().contains(query) ||
          cell.location.toLowerCase().contains(query);
      final matchesCategory = selectedCategory == 'Все' || cell.category == selectedCategory;
      final matchesLocation = selectedLocation == 'Все' || cell.location == selectedLocation;
      final matchesStatus = selectedStatus == null || cell.status == selectedStatus;
      return matchesQuery && matchesCategory && matchesLocation && matchesStatus;
    }).toList();
  }

  void login(String name, UserRole selectedRole) {
    userName = name.trim().isEmpty ? 'Иванов И.' : name.trim();
    role = selectedRole;
    isLoggedIn = true;
    _startSensorSimulation();
    notifyListeners();
  }

  void logout() {
    _timer?.cancel();
    isLoggedIn = false;
    notifyListeners();
  }

  void _startSensorSimulation() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 18), (_) {
      if (!simulateSensor) return;
      final weightCells = cells.where((c) => c.type == AccountingType.weight && c.current > 1).toList();
      if (weightCells.isEmpty) return;
      final cell = weightCells[Random().nextInt(weightCells.length)];
      final old = cell.current;
      final change = cell.unit == 'г' ? -10.0 : -1.0;
      cell.current = max(0, cell.current + change);
      if (cell.unitWeight != null && cell.tareWeight != null) {
        cell.totalWeight = cell.tareWeight! + cell.current * cell.unitWeight!;
      }
      cell.updatedAt = DateTime.now();
      operations.insert(0, StockOperation(
        id: 'OP-${DateTime.now().millisecondsSinceEpoch}',
        cellId: cell.id,
        type: OperationType.taken,
        amount: change,
        oldValue: old,
        newValue: cell.current,
        user: 'Автоматически',
        source: 'Весовой датчик',
        date: DateTime.now(),
      ));
      if (cell.current <= cell.minimum) _createLowNotification(cell);
      notifyListeners();
    });
  }

  void _createLowNotification(StockCell cell) {
    if (notifications.any((n) => n.cellId == cell.id && !n.isRead)) return;
    notifications.insert(0, StockNotification(
      id: 'N-${DateTime.now().millisecondsSinceEpoch}',
      cellId: cell.id,
      title: '${cell.name} заканчивается',
      message: 'Осталось ${formatAmount(cell.current)} ${cell.unit}. Минимум: ${formatAmount(cell.minimum)} ${cell.unit}.',
      createdAt: DateTime.now(),
      kind: cell.status,
    ));
  }

  StockCell cellById(String id) => cells.firstWhere((c) => c.id == id);

  void setSearch(String value) { searchQuery = value; notifyListeners(); }
  void setCategory(String value) { selectedCategory = value; notifyListeners(); }
  void setLocation(String value) { selectedLocation = value; notifyListeners(); }
  void setStatus(CellStatus? value) { selectedStatus = value; notifyListeners(); }
  void clearFilters() {
    selectedCategory = 'Все'; selectedLocation = 'Все'; selectedStatus = null; searchQuery = ''; notifyListeners();
  }

  void correctStock(String cellId, double value, String reason) {
    final cell = cellById(cellId);
    final old = cell.current;
    cell.current = max(0, value);
    cell.updatedAt = DateTime.now();
    if (cell.unitWeight != null && cell.tareWeight != null) {
      cell.totalWeight = cell.tareWeight! + cell.current * cell.unitWeight!;
    }
    operations.insert(0, StockOperation(
      id: 'OP-${DateTime.now().millisecondsSinceEpoch}', cellId: cellId,
      type: OperationType.correction, amount: cell.current - old,
      oldValue: old, newValue: cell.current, user: userName,
      source: 'Ручной ввод', date: DateTime.now(), note: reason,
    ));
    notifyListeners();
  }

  void changeQrStock(String cellId, double delta) {
    final cell = cellById(cellId);
    final old = cell.current;
    cell.current = max(0, cell.current + delta);
    cell.updatedAt = DateTime.now();
    operations.insert(0, StockOperation(
      id: 'OP-${DateTime.now().millisecondsSinceEpoch}', cellId: cellId,
      type: delta < 0 ? OperationType.taken : OperationType.returned,
      amount: delta, oldValue: old, newValue: cell.current, user: userName,
      source: 'QR', date: DateTime.now(),
    ));
    if (cell.current <= cell.minimum) _createLowNotification(cell);
    notifyListeners();
  }

  bool addToPurchases(String cellId, {double? quantity}) {
    final cell = cellById(cellId);
    final existing = purchases.where((p) => p.cellId == cellId && p.status != PurchaseStatus.bought).toList();
    if (existing.isNotEmpty) return false;
    purchases.insert(0, PurchaseItem(
      id: 'P-${DateTime.now().millisecondsSinceEpoch}', cellId: cellId,
      material: cell.name, quantity: quantity ?? max(cell.minimum * 2, 1),
      unit: cell.unit, addedBy: userName, createdAt: DateTime.now(),
      priority: cell.status == CellStatus.critical ? PurchasePriority.urgent : PurchasePriority.normal,
    ));
    notifyListeners();
    return true;
  }

  void updatePurchaseStatus(PurchaseItem item, PurchaseStatus status) {
    item.status = status;
    notifyListeners();
  }

  void removePurchase(PurchaseItem item) { purchases.remove(item); notifyListeners(); }
  void markNotificationRead(StockNotification item) { item.isRead = true; notifyListeners(); }
  void markAllRead() { for (final item in notifications) { item.isRead = true; } notifyListeners(); }
  void setNotificationsEnabled(bool value) { notificationsEnabled = value; notifyListeners(); }
  void setSimulateSensor(bool value) { simulateSensor = value; notifyListeners(); }

  void addCell(StockCell cell) { cells.add(cell); notifyListeners(); }

  static String formatAmount(double value) => value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) {
    final result = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(result != null, 'AppScope не найден');
    return result!.notifier!;
  }
}
