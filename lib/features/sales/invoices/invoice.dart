/// A sales invoice, as it appears in lists and in the detail
/// (FLUTTER_PROJECT.md section 4). Every money value comes from the server;
/// the app only shows it and never calculates with it.
class Invoice {
  const Invoice({
    required this.id,
    required this.customerId,
    required this.status,
    required this.currency,
    required this.exchangeRate,
    required this.taxInclusive,
    required this.subtotal,
    required this.taxTotal,
    required this.total,
    required this.amountPaid,
    required this.amountCredited,
    required this.balanceDue,
    required this.createdAt,
    required this.updatedAt,
    this.number,
    this.issueDate,
    this.dueDate,
    this.notes,
  });

  final String id;
  final String customerId;

  /// Null until the invoice is issued.
  final String? number;

  /// draft, issued, partially_paid, paid or void.
  final String status;
  final String? issueDate;
  final String? dueDate;
  final String currency;
  final double exchangeRate;
  final bool taxInclusive;
  final double subtotal;
  final double taxTotal;
  final double total;
  final double amountPaid;
  final double amountCredited;
  final double balanceDue;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    id: json['id'] as String,
    customerId: json['customer_id'] as String,
    number: json['number'] as String?,
    status: json['status'] as String,
    issueDate: json['issue_date'] as String?,
    dueDate: json['due_date'] as String?,
    currency: json['currency'] as String? ?? '',
    exchangeRate: (json['exchange_rate'] as num?)?.toDouble() ?? 1,
    taxInclusive: json['tax_inclusive'] as bool? ?? false,
    subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
    taxTotal: (json['tax_total'] as num?)?.toDouble() ?? 0,
    total: (json['total'] as num?)?.toDouble() ?? 0,
    amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0,
    amountCredited: (json['amount_credited'] as num?)?.toDouble() ?? 0,
    balanceDue: (json['balance_due'] as num?)?.toDouble() ?? 0,
    notes: json['notes'] as String?,
    createdAt: json['created_at'] as String? ?? '',
    updatedAt: json['updated_at'] as String? ?? '',
  );

  bool get isDraft => status == 'draft';

  /// Issued or partly paid: a payment can be recorded and it can be voided.
  bool get isOpen => status == 'issued' || status == 'partially_paid';
}

/// One line of an invoice, with the server's line amounts.
class InvoiceItem {
  const InvoiceItem({
    required this.id,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.discountPct,
    required this.taxRate,
    required this.lineNet,
    required this.lineTax,
    required this.lineTotal,
    this.productId,
  });

  final String id;
  final String? productId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final double taxRate;
  final double lineNet;
  final double lineTax;
  final double lineTotal;

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
    id: json['id'] as String,
    productId: json['product_id'] as String?,
    description: json['description'] as String? ?? '',
    quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
    unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
    discountPct: (json['discount_pct'] as num?)?.toDouble() ?? 0,
    taxRate: (json['tax_rate'] as num?)?.toDouble() ?? 0,
    lineNet: (json['line_net'] as num?)?.toDouble() ?? 0,
    lineTax: (json['line_tax'] as num?)?.toDouble() ?? 0,
    lineTotal: (json['line_total'] as num?)?.toDouble() ?? 0,
  );
}

/// An invoice with its lines. In the JSON the lines sit at the same level as
/// the invoice fields.
class InvoiceDetail {
  const InvoiceDetail(this.invoice, this.items);

  final Invoice invoice;
  final List<InvoiceItem> items;

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) => InvoiceDetail(
    Invoice.fromJson(json),
    (json['items'] as List? ?? [])
        .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// One line the form sends. Only what the user filled in is sent; the server
/// fills the rest from the product (description, unit price, tax rate).
class InvoiceItemInput {
  const InvoiceItemInput({
    required this.quantity,
    this.productId,
    this.description,
    this.unitPrice,
    this.discountPct,
    this.taxRate,
  });

  final String? productId;
  final String? description;
  final double quantity;
  final double? unitPrice;
  final double? discountPct;
  final double? taxRate;

  Map<String, dynamic> toJson() => {
    if (productId != null) 'product_id': productId,
    if (description != null) 'description': description,
    'quantity': quantity,
    if (unitPrice != null) 'unit_price': unitPrice,
    if (discountPct != null) 'discount_pct': discountPct,
    if (taxRate != null) 'tax_rate': taxRate,
  };
}

/// What the create form sends. Everything except the customer and the lines is
/// optional and left out when empty, so the server applies its defaults.
class InvoiceInput {
  const InvoiceInput({
    required this.customerId,
    required this.items,
    required this.taxInclusive,
    this.issueDate,
    this.dueDate,
    this.currency,
    this.exchangeRate,
    this.notes,
  });

  final String customerId;
  final String? issueDate;
  final String? dueDate;
  final String? currency;

  /// Only for a currency other than the organization's base currency.
  final double? exchangeRate;
  final bool taxInclusive;
  final String? notes;
  final List<InvoiceItemInput> items;

  Map<String, dynamic> toJson() => {
    'customer_id': customerId,
    if (issueDate != null) 'issue_date': issueDate,
    if (dueDate != null) 'due_date': dueDate,
    if (currency != null) 'currency': currency,
    if (exchangeRate != null) 'exchange_rate': exchangeRate,
    'tax_inclusive': taxInclusive,
    if (notes != null) 'notes': notes,
    'items': [for (final item in items) item.toJson()],
  };
}
