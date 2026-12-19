import '../models/cell.dart';
import 'data_exceptions.dart';

/// Общие проверки данных для DemoDataSource и ApiDataSource.
/// Все проверки бросают ValidationException с текстом для пользователя.

void validateCell(Cell cell) {
  if (cell.name.trim().isEmpty) {
    throw const ValidationException('Введите название ячейки');
  }
  if (cell.material.trim().isEmpty) {
    throw const ValidationException('Введите материал');
  }
  if (cell.unit.trim().isEmpty) {
    throw const ValidationException('Введите единицы измерения');
  }
  validateMinStock(cell.minStock);
  validateCalibration(tareG: cell.tareG, unitMassG: cell.unitMassG);
  validateWeightError(cell.weightErrorG);
}

void validateMinStock(int minStock) {
  if (minStock < 0) {
    throw const ValidationException(
      'Минимальный запас не может быть отрицательным',
    );
  }
}

void validateCalibration({required double tareG, required double unitMassG}) {
  if (!tareG.isFinite || tareG < 0) {
    throw const ValidationException('Масса тары не может быть отрицательной');
  }
  if (!unitMassG.isFinite || unitMassG <= 0) {
    throw const ValidationException('Масса детали должна быть больше нуля');
  }
}

/// Погрешность веса: конечное число не меньше нуля (0 — «не задана»).
void validateWeightError(double weightErrorG) {
  if (!weightErrorG.isFinite || weightErrorG < 0) {
    throw const ValidationException(
      'Погрешность веса не может быть отрицательной',
    );
  }
}

/// Возвращает комментарий без пробелов по краям или бросает исключение,
/// если комментарий пустой.
String requireComment(String comment) {
  final text = comment.trim();
  if (text.isEmpty) {
    throw const ValidationException('Комментарий обязателен');
  }
  return text;
}
