/// Ячейка: один тип деталей, количество вычисляется по массе.
class Cell {
  const Cell({
    required this.id,
    required this.name,
    required this.material,
    required this.unit,
    required this.minStock,
    required this.tareG,
    required this.unitMassG,
    this.location = '',
    this.iconKey = 'inventory',
  });

  final String id;
  final String name;
  final String material;
  final String unit;

  /// Минимальный запас, в единицах учёта.
  final int minStock;

  /// Масса пустого лотка, г.
  final double tareG;

  /// Масса одной детали, г.
  final double unitMassG;
  final String location;

  /// Ключ значка; соответствие значкам задаётся в интерфейсе.
  final String iconKey;

  Cell copyWith({
    String? id,
    String? name,
    String? material,
    String? unit,
    int? minStock,
    double? tareG,
    double? unitMassG,
    String? location,
    String? iconKey,
  }) {
    return Cell(
      id: id ?? this.id,
      name: name ?? this.name,
      material: material ?? this.material,
      unit: unit ?? this.unit,
      minStock: minStock ?? this.minStock,
      tareG: tareG ?? this.tareG,
      unitMassG: unitMassG ?? this.unitMassG,
      location: location ?? this.location,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  factory Cell.fromJson(Map<String, dynamic> json) {
    return Cell(
      id: json['id'] as String,
      name: json['name'] as String,
      material: json['material'] as String,
      unit: json['unit'] as String,
      minStock: (json['min_stock'] as num).toInt(),
      tareG: (json['tare_g'] as num).toDouble(),
      unitMassG: (json['unit_mass_g'] as num).toDouble(),
      location: json['location'] as String? ?? '',
      iconKey: json['icon_key'] as String? ?? 'inventory',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'material': material,
      'unit': unit,
      'min_stock': minStock,
      'tare_g': tareG,
      'unit_mass_g': unitMassG,
      'location': location,
      'icon_key': iconKey,
    };
  }
}
