import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_reader/invoice.dart';
import 'package:invoice_reader/sample.dart';

void main() {
  test('the sample shows the one wrong line', () {
    expect(sampleInvoice.problems, [
      'Line 3: 45 x 12 is 540, but the invoice says 550.',
    ]);
  });

  test('a correct invoice with tax has no problems', () {
    const invoice = Invoice(
      number: '1',
      lines: [
        InvoiceLine(description: 'A', quantity: 3, unitPrice: 0.1, amount: 0.3),
      ],
      subtotal: 0.3,
      tax: 0.04,
      total: 0.34,
    );
    expect(invoice.problems, isEmpty);
  });

  test('wrong sums and missing details are reported', () {
    const invoice = Invoice(
      lines: [InvoiceLine(description: 'A', amount: 10)],
      subtotal: 12,
      tax: 1,
      total: 20,
    );
    expect(invoice.problems, [
      'The lines add up to 10, but the invoice says 12 before tax.',
      'Subtotal plus tax is 13, but the total says 20.',
      'No invoice number was found.',
    ]);
  });

  test('spreadsheet text is quoted and cannot run as a formula', () {
    const invoice = Invoice(
      number: '7',
      currency: 'EUR',
      lines: [
        InvoiceLine(description: 'Peas, "fine"', quantity: 2, amount: -5),
        InvoiceLine(description: '=1+1'),
      ],
    );
    expect(invoice.toCsv().split('\r\n').skip(1), [
      '7,"Peas, ""fine""",2.0,,-5.0,EUR',
      "7,'=1+1,,,,EUR",
    ]);
  });

  test('numbers are easy to read', () {
    expect(formatNumber(1234567.5), '1,234,567.50');
    expect(formatNumber(3), '3');
    expect(formatNumber(-1500), '-1,500');
  });
}
