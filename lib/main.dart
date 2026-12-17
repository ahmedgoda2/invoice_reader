import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'invoice.dart';
import 'invoice_api.dart';
import 'sample.dart';

void main() => runApp(InvoiceReaderApp(api: InvoiceApi()));

const _rust = Color(0xFFB4472E);

class InvoiceReaderApp extends StatelessWidget {
  const InvoiceReaderApp({super.key, required this.api});

  final InvoiceApi api;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Invoice Reader',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _rust,
        primary: _rust,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFEEF0F2),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: ReaderScreen(api: api),
  );
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.api});

  final InvoiceApi api;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  // Kept in memory only, so closing the page forgets it.
  final _key = TextEditingController();
  InvoiceFile? _file;
  Invoice? _invoice;
  String? _error;
  bool _isSample = false;
  bool _reading = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final picked = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Invoices',
          extensions: InvoiceFile.extensions,
          mimeTypes: const [
            'application/pdf',
            'image/png',
            'image/jpeg',
            'image/webp',
          ],
        ),
      ],
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _invoice = null;
      _error = null;
      _isSample = false;
      try {
        _file = InvoiceFile.checked(picked.name, bytes);
      } on ReadException catch (e) {
        _file = null;
        _error = e.message;
      }
    });
  }

  Future<void> _read() async {
    final key = _key.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Enter your Claude API key first.');
      return;
    }
    setState(() {
      _reading = true;
      _error = null;
      _invoice = null;
    });
    try {
      final invoice = await widget.api.read(_file!, apiKey: key);
      if (mounted) setState(() => _invoice = invoice);
    } on ReadException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _openSample() async {
    final data = await rootBundle.load(sampleImage);
    if (!mounted) return;
    setState(() {
      _file = InvoiceFile.checked(
        'sample_invoice.png',
        data.buffer.asUint8List(),
      );
      _invoice = sampleInvoice;
      _isSample = true;
      _error = null;
    });
  }

  Future<void> _copyCsv() async {
    await Clipboard.setData(ClipboardData(text: _invoice!.toCsv()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied. Paste it into a spreadsheet.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, size) {
            final wide = size.maxWidth >= 900;
            final left = _document();
            final right = _result();
            return SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 32 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Invoice Reader',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Claude copies the details from a photo or PDF. '
                        'The app then checks the arithmetic.',
                        style: text.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: left),
                            const SizedBox(width: 24),
                            Expanded(flex: 7, child: right),
                          ],
                        )
                      else ...[
                        left,
                        const SizedBox(height: 16),
                        right,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _document() {
    final file = _file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _reading ? null : _choose,
              icon: const Icon(Icons.upload_file),
              label: const Text('Choose an invoice'),
            ),
            OutlinedButton(
              onPressed: _reading ? null : _openSample,
              child: const Text('See a sample'),
            ),
          ],
        ),
        if (file != null && !_isSample) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _key,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Your Claude API key',
              helperText:
                  'Sent only to the Claude API, and forgotten when you close '
                  'the page. Reading an invoice uses your API credit.',
              helperMaxLines: 3,
            ),
            onSubmitted: (_) => _reading ? null : _read(),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _reading ? null : _read,
            child: Text(_reading ? 'Reading...' : 'Read this invoice'),
          ),
        ],
        if (file != null) ...[
          const SizedBox(height: 16),
          if (file.isPdf)
            ListTile(
              tileColor: Colors.white,
              leading: const Icon(Icons.picture_as_pdf, color: _rust),
              title: Text(file.name),
            )
          else
            Image.memory(
              file.bytes,
              semanticLabel: 'The chosen invoice, ${file.name}',
              errorBuilder: (_, _, _) =>
                  const Text('This picture could not be shown.'),
            ),
        ],
      ],
    );
  }

  Widget _result() {
    final invoice = _invoice;
    final Widget child;
    if (_reading) {
      child = const Row(
        children: [
          SizedBox.square(dimension: 24, child: CircularProgressIndicator()),
          SizedBox(width: 16),
          Expanded(child: Text('Reading the invoice. This can take a minute.')),
        ],
      );
    } else if (_error != null) {
      child = _Note(
        icon: Icons.error_outline,
        color: Theme.of(context).colorScheme.error,
        lines: [_error!],
      );
    } else if (invoice == null) {
      child = Text(
        _file == null
            ? 'Choose an invoice, or open the sample to see a result.'
            : 'Ready to read ${_file!.name}.',
      );
    } else {
      child = _InvoiceView(
        invoice: invoice,
        isSample: _isSample,
        onCopy: _copyCsv,
      );
    }
    return ColoredBox(
      color: Colors.white,
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

class _InvoiceView extends StatelessWidget {
  const _InvoiceView({
    required this.invoice,
    required this.isSample,
    required this.onCopy,
  });

  final Invoice invoice;
  final bool isSample;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final problems = invoice.problems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSample) ...[
          const Text(
            'This sample result is saved in the app. No AI request was made.',
          ),
          const SizedBox(height: 16),
        ],
        if (problems.isEmpty)
          const _Note(
            icon: Icons.check_circle_outline,
            color: Color(0xFF2B6E4F),
            lines: ['The arithmetic adds up. Compare the details yourself.'],
          )
        else
          _Note(
            icon: Icons.report_problem_outlined,
            color: _rust,
            lines: problems,
          ),
        const SizedBox(height: 20),
        _Field('Invoice number', invoice.number),
        _Field('Date', invoice.date),
        _Field('Seller', invoice.seller),
        _Field('Buyer', invoice.buyer),
        _Field('Currency', invoice.currency),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, size) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: size.maxWidth),
              child: DataTable(
                horizontalMargin: 0,
                columnSpacing: size.maxWidth < 420 ? 10 : 20,
                dataRowMaxHeight: double.infinity,
                columns: const [
                  DataColumn(label: Text('Description')),
                  DataColumn(label: Text('Quantity'), numeric: true),
                  DataColumn(label: Text('Unit price'), numeric: true),
                  DataColumn(label: Text('Amount'), numeric: true),
                ],
                rows: [
                  for (final line in invoice.lines)
                    DataRow(
                      cells: [
                        DataCell(
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: size.maxWidth < 420 ? 90 : 260,
                            ),
                            child: Text(line.description),
                          ),
                        ),
                        DataCell(Text(_number(line.quantity))),
                        DataCell(Text(_number(line.unitPrice))),
                        DataCell(Text(_number(line.amount))),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Field('Subtotal', _number(invoice.subtotal)),
        _Field('Tax', _number(invoice.tax)),
        _Field('Total', _number(invoice.total), style: text.titleLarge),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: onCopy,
            icon: const Icon(Icons.copy),
            label: const Text('Copy lines for a spreadsheet'),
          ),
        ),
      ],
    );
  }

  static String _number(double? value) =>
      value == null ? 'Not found' : formatNumber(value);
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.style});

  final String label;
  final String? value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(label, style: const TextStyle(color: Color(0xFF5B6168))),
        ),
        Expanded(child: SelectableText(value ?? 'Not found', style: style)),
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.color, required this.lines});

  final IconData icon;
  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final line in lines) Text(line)],
            ),
          ),
        ],
      ),
    ),
  );
}
