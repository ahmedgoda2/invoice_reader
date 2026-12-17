/// One row of the goods or services table.
class InvoiceLine {
  const InvoiceLine({
    required this.description,
    this.quantity,
    this.unitPrice,
    this.amount,
  });

  factory InvoiceLine.fromJson(Map<String, dynamic> json) => InvoiceLine(
    description: json['description'] as String,
    quantity: (json['quantity'] as num?)?.toDouble(),
    unitPrice: (json['unit_price'] as num?)?.toDouble(),
    amount: (json['amount'] as num?)?.toDouble(),
  );

  final String description;
  final double? quantity;
  final double? unitPrice;
  final double? amount;
}

/// What was read from an invoice. A null field was not on the paper.
class Invoice {
  const Invoice({
    this.number,
    this.date,
    this.seller,
    this.buyer,
    this.currency,
    this.lines = const [],
    this.subtotal,
    this.tax,
    this.total,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    number: json['invoice_number'] as String?,
    date: json['invoice_date'] as String?,
    seller: json['seller'] as String?,
    buyer: json['buyer'] as String?,
    currency: json['currency'] as String?,
    lines: [
      for (final line in json['lines'] as List)
        InvoiceLine.fromJson(line as Map<String, dynamic>),
    ],
    subtotal: (json['subtotal'] as num?)?.toDouble(),
    tax: (json['tax'] as num?)?.toDouble(),
    total: (json['total'] as num?)?.toDouble(),
  );

  final String? number;
  final String? date;
  final String? seller;
  final String? buyer;
  final String? currency;
  final List<InvoiceLine> lines;
  final double? subtotal;
  final double? tax;
  final double? total;

  /// Differences in the invoice's own arithmetic.
  ///
  /// The model only copies what is printed. These checks are plain code, so a
  /// misread digit or a mistake on the paper shows up here.
  List<String> get problems {
    final found = <String>[];
    for (final (index, line) in lines.indexed) {
      final (quantity, price, amount) = (
        line.quantity,
        line.unitPrice,
        line.amount,
      );
      if (quantity == null || price == null || amount == null) continue;
      if (!_same(quantity * price, amount)) {
        found.add(
          'Line ${index + 1}: ${formatNumber(quantity)} x '
          '${formatNumber(price)} is ${formatNumber(quantity * price)}, '
          'but the invoice says ${formatNumber(amount)}.',
        );
      }
    }

    final amounts = [for (final line in lines) line.amount];
    final beforeTax = subtotal ?? (total == null ? null : total! - (tax ?? 0));
    if (amounts.isNotEmpty && !amounts.contains(null) && beforeTax != null) {
      final sum = amounts.fold(0.0, (a, b) => a + b!);
      if (!_same(sum, beforeTax)) {
        found.add(
          'The lines add up to ${formatNumber(sum)}, but the invoice says '
          '${formatNumber(beforeTax)} before tax.',
        );
      }
    }

    if (subtotal != null && total != null) {
      final expected = subtotal! + (tax ?? 0);
      if (!_same(expected, total!)) {
        found.add(
          'Subtotal plus tax is ${formatNumber(expected)}, but the total '
          'says ${formatNumber(total!)}.',
        );
      }
    }
    if (number == null) found.add('No invoice number was found.');
    if (total == null) found.add('No total was found.');
    return found;
  }

  /// The lines as a table that opens in a spreadsheet.
  String toCsv() => [
    'invoice_number,description,quantity,unit_price,amount,currency',
    for (final line in lines)
      [
        number ?? '',
        line.description,
        line.quantity ?? '',
        line.unitPrice ?? '',
        line.amount ?? '',
        currency ?? '',
      ].map(_csvCell).join(','),
  ].join('\r\n');

  static bool _same(double a, double b) => (a - b).abs() < 0.015;

  static String _csvCell(Object value) {
    var text = '$value';
    // A spreadsheet would run text that starts like a formula.
    if (value is String && RegExp(r'^[=+\-@\t\r]').hasMatch(text)) {
      text = "'$text";
    }
    return RegExp('[",\r\n]').hasMatch(text)
        ? '"${text.replaceAll('"', '""')}"'
        : text;
  }
}

/// 1234.5 as `1,234.50`, and 3.0 as `3`.
String formatNumber(double value) {
  final fixed = value.toStringAsFixed(2);
  final dot = fixed.indexOf('.');
  final whole = fixed
      .substring(0, dot)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  final cents = fixed.substring(dot);
  return cents == '.00' ? whole : '$whole$cents';
}
