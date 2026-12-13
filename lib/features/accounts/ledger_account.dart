/// One account of the chart of accounts (read-only in the app). Called
/// "LedgerAccount" so it is never confused with the signed-in Account.
class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.isActive,
    this.parentId,
  });

  final String id;
  final String? parentId;
  final String code;
  final String name;
  final String type;
  final bool isActive;

  factory LedgerAccount.fromJson(Map<String, dynamic> json) => LedgerAccount(
    id: json['id'] as String,
    parentId: json['parent_id'] as String?,
    code: json['code'] as String? ?? '',
    name: json['name'] as String? ?? '',
    type: json['type'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? true,
  );

  /// "cost_of_sales" becomes "Cost of sales".
  String get typeLabel {
    final text = type.replaceAll('_', ' ').trim();
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }
}
