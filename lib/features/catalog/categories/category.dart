/// A product category (FLUTTER_PROJECT.md section 4). A category can sit
/// inside another one through [parentId].
class Category {
  const Category({required this.id, required this.name, this.parentId});

  final String id;
  final String? parentId;
  final String name;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    parentId: json['parent_id'] as String?,
    name: json['name'] as String,
  );
}

/// What the form sends. A null parent_id clears the parent.
class CategoryInput {
  const CategoryInput({required this.name, this.parentId});

  final String name;
  final String? parentId;

  Map<String, dynamic> toJson() => {'parent_id': parentId, 'name': name};
}
