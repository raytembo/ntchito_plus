/// Payment methods: API value -> label (FLUTTER_PROJECT.md section 4).
const paymentMethodLabels = <String, String>{
  'cash': 'Cash',
  'airtel_money': 'Airtel Money',
  'tnm_mpamba': 'TNM Mpamba',
  'card': 'Card',
  'bank_transfer': 'Bank transfer',
  'cheque': 'Cheque',
};

/// The label for an API method value (unknown values are shown as sent).
String paymentMethodLabel(String method) => paymentMethodLabels[method] ?? method;

/// Mobile money payments need the transaction id as their reference.
bool isMobileMoney(String? method) =>
    method == 'airtel_money' || method == 'tnm_mpamba';

/// A recorded payment (FLUTTER_PROJECT.md section 4). [unallocated] is the part
/// not applied to an invoice (a customer deposit), as calculated by the server.
class SalesPayment {
  const SalesPayment({
    required this.id,
    required this.customerId,
    required this.number,
    required this.method,
    required this.status,
    required this.amount,
    required this.currency,
    required this.exchangeRate,
    required this.paidAt,
    required this.unallocated,
    required this.createdAt,
    this.accountId,
    this.reference,
    this.idempotencyKey,
    this.notes,
  });

  final String id;
  final String customerId;
  final String? accountId;
  final String number;
  final String method;
  final String status;
  final double amount;
  final String currency;
  final double exchangeRate;
  final String paidAt;
  final String? reference;
  final String? idempotencyKey;
  final String? notes;
  final double unallocated;
  final String createdAt;

  factory SalesPayment.fromJson(Map<String, dynamic> json) => SalesPayment(
    id: json['id'] as String,
    customerId: json['customer_id'] as String,
    accountId: json['account_id'] as String?,
    number: json['number'] as String? ?? '',
    method: json['method'] as String? ?? '',
    status: json['status'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    currency: json['currency'] as String? ?? '',
    exchangeRate: (json['exchange_rate'] as num?)?.toDouble() ?? 1,
    paidAt: json['paid_at'] as String? ?? '',
    reference: json['reference'] as String?,
    idempotencyKey: json['idempotency_key'] as String?,
    notes: json['notes'] as String?,
    unallocated: (json['unallocated'] as num?)?.toDouble() ?? 0,
    createdAt: json['created_at'] as String? ?? '',
  );
}

/// Part of a payment applied to one invoice.
class PaymentAllocation {
  const PaymentAllocation({required this.salesInvoiceId, required this.amount});

  final String salesInvoiceId;
  final double amount;

  factory PaymentAllocation.fromJson(Map<String, dynamic> json) =>
      PaymentAllocation(
        salesInvoiceId: json['sales_invoice_id'] as String,
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
      );
}

/// A payment with its allocations. In the JSON the allocations sit at the same
/// level as the payment fields.
class PaymentDetail {
  const PaymentDetail(this.payment, this.allocations);

  final SalesPayment payment;
  final List<PaymentAllocation> allocations;

  factory PaymentDetail.fromJson(Map<String, dynamic> json) => PaymentDetail(
    SalesPayment.fromJson(json),
    (json['allocations'] as List? ?? [])
        .map((e) => PaymentAllocation.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// One allocation the form sends.
class AllocationInput {
  const AllocationInput({required this.salesInvoiceId, required this.amount});

  final String salesInvoiceId;
  final double amount;

  Map<String, dynamic> toJson() => {
    'sales_invoice_id': salesInvoiceId,
    'amount': amount,
  };
}

/// What the payment form sends. [idempotencyKey] is created once when the form
/// opens and is the same on every attempt, so a retry can never create a second
/// payment. Empty optional fields are left out.
class PaymentInput {
  const PaymentInput({
    required this.customerId,
    required this.method,
    required this.amount,
    required this.idempotencyKey,
    required this.paidAt,
    this.currency,
    this.exchangeRate,
    this.reference,
    this.notes,
    this.allocations = const [],
  });

  final String customerId;
  final String method;
  final double amount;
  final String idempotencyKey;

  /// RFC 3339, UTC.
  final String paidAt;
  final String? currency;

  /// Only for a currency other than the organization's base currency.
  final double? exchangeRate;
  final String? reference;
  final String? notes;
  final List<AllocationInput> allocations;

  Map<String, dynamic> toJson() => {
    'customer_id': customerId,
    'method': method,
    'amount': amount,
    'idempotency_key': idempotencyKey,
    'paid_at': paidAt,
    if (currency != null) 'currency': currency,
    if (exchangeRate != null) 'exchange_rate': exchangeRate,
    if (reference != null) 'reference': reference,
    if (notes != null) 'notes': notes,
    if (allocations.isNotEmpty)
      'allocations': [for (final a in allocations) a.toJson()],
  };
}

/// What "Record payment" on an invoice passes to the form, so the customer and
/// the invoice are already chosen. The balance is copied as is (no arithmetic).
class PaymentPreset {
  const PaymentPreset({
    required this.customerId,
    required this.invoiceId,
    required this.currency,
    required this.balanceDue,
  });

  final String customerId;
  final String invoiceId;
  final String currency;
  final double balanceDue;
}
