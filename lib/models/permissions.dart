import 'role.dart';

/// Права роли. Проверяются в AuthorizedDataSource, а экраны используют те же
/// значения, чтобы скрывать недоступные действия.
class Permissions {
  const Permissions._({
    required this.canMarkManual,
    required this.canViewPurchase,
    required this.canMarkOrdered,
    required this.canEditMinStock,
    required this.canExport,
    required this.canCalibrate,
    required this.canCorrectStock,
    required this.canEditCells,
    required this.canEditServerSettings,
    required this.canManageUsers,
  });

  factory Permissions.forRole(Role role) => switch (role) {
        Role.employee => employee,
        Role.purchaser => purchaser,
        Role.admin => admin,
      };

  static const Permissions employee = Permissions._(
    canMarkManual: true,
    canViewPurchase: false,
    canMarkOrdered: false,
    canEditMinStock: false,
    canExport: false,
    canCalibrate: false,
    canCorrectStock: false,
    canEditCells: false,
    canEditServerSettings: false,
    canManageUsers: false,
  );

  static const Permissions purchaser = Permissions._(
    canMarkManual: true,
    canViewPurchase: true,
    canMarkOrdered: true,
    canEditMinStock: true,
    canExport: true,
    canCalibrate: false,
    canCorrectStock: false,
    canEditCells: false,
    canEditServerSettings: false,
    canManageUsers: false,
  );

  static const Permissions admin = Permissions._(
    canMarkManual: true,
    canViewPurchase: true,
    canMarkOrdered: true,
    canEditMinStock: true,
    canExport: true,
    canCalibrate: true,
    canCorrectStock: true,
    canEditCells: true,
    canEditServerSettings: true,
    canManageUsers: true,
  );

  /// Ручная отметка «взял / положил».
  final bool canMarkManual;
  final bool canViewPurchase;

  /// Отметка «заказано» в закупке.
  final bool canMarkOrdered;
  final bool canEditMinStock;

  /// Отправка и копирование списка закупки.
  final bool canExport;
  final bool canCalibrate;

  /// Коррекция остатка администратором.
  final bool canCorrectStock;

  /// Создание, изменение и удаление ячеек.
  final bool canEditCells;
  final bool canEditServerSettings;
  final bool canManageUsers;
}
