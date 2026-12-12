/// A warehouse (FLUTTER_PROJECT.md section 4).
class Warehouse {
  const Warehouse({
    required this.id,
    required this.code,
    required this.name,
    required this.isDefault,
    required this.isActive,
    this.address,
  });

  final String id;
  final String code;
  final String name;
  final String? address;
  final bool isDefault;
  final bool isActive;

  factory Warehouse.fromJson(Map<String, dynamic> json) => Warehouse(
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
    address: json['address'] as String?,
    isDefault: json['is_default'] as bool? ?? false,
    isActive: json['is_active'] as bool? ?? true,
  );
}

/// What the form sends. PUT replaces the whole warehouse, so all fields go;
/// an empty address is sent as null and really clears it.
class WarehouseInput {
  const WarehouseInput({
    required this.code,
    required this.name,
    required this.isDefault,
    required this.isActive,
    this.address,
  });

  final String code;
  final String name;
  final String? address;
  final bool isDefault;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'address': address,
    'is_default': isDefault,
    'is_active': isActive,
  };
}
