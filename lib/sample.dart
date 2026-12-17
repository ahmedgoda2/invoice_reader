import 'invoice.dart';

const sampleImage = 'assets/sample_invoice.png';

/// What is printed on the sample picture, typed by hand.
///
/// The third line is wrong on purpose, to show the arithmetic check.
const sampleInvoice = Invoice(
  number: 'NV-1042',
  date: '2026-03-14',
  seller: 'Nile Valley Samples',
  buyer: 'Example Foods Ltd',
  currency: 'USD',
  lines: [
    InvoiceLine(
      description: 'Frozen strawberries, 10 kg',
      quantity: 120,
      unitPrice: 14.5,
      amount: 1740,
    ),
    InvoiceLine(
      description: 'Frozen green beans, 10 kg',
      quantity: 80,
      unitPrice: 9.25,
      amount: 740,
    ),
    InvoiceLine(
      description: 'Frozen okra, 10 kg',
      quantity: 45,
      unitPrice: 12,
      amount: 550,
    ),
  ],
  subtotal: 3030,
  tax: 0,
  total: 3030,
);
