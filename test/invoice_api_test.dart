import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:invoice_reader/invoice_api.dart';

final _png = InvoiceFile.checked('a.PNG', Uint8List.fromList([1, 2, 3]));

const _answer = {
  'invoice_number': 'A-1',
  'invoice_date': null,
  'seller': 'شركة المثال',
  'buyer': null,
  'currency': 'EGP',
  'lines': [
    {'description': 'بازلاء', 'quantity': 2, 'unit_price': 5, 'amount': 10},
  ],
  'subtotal': null,
  'tax': null,
  'total': 10,
};

http.Response _reply(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Future<String> _errorFrom(http.Response reply) async {
  final api = InvoiceApi(client: MockClient((_) async => reply));
  try {
    await api.read(_png, apiKey: 'test');
  } on ReadException catch (e) {
    return e.message;
  }
  return 'no error';
}

void main() {
  test('the request has the picture, the key and the schema', () async {
    late http.Request sent;
    final api = InvoiceApi(
      client: MockClient((request) async {
        sent = request;
        return _reply({
          'stop_reason': 'end_turn',
          'content': [
            {'type': 'thinking', 'thinking': ''},
            {'type': 'text', 'text': jsonEncode(_answer)},
          ],
        });
      }),
    );
    final invoice = await api.read(_png, apiKey: 'test');

    expect(sent.url.host, 'api.anthropic.com');
    expect(sent.headers['x-api-key'], 'test');
    expect(sent.body, isNot(contains('"test"')));
    final body = jsonDecode(sent.body) as Map;
    expect(body['output_config']['format']['type'], 'json_schema');
    final picture = body['messages'][0]['content'][0] as Map;
    expect(picture['type'], 'image');
    expect(picture['source']['media_type'], 'image/png');
    expect(picture['source']['data'], 'AQID');

    expect(invoice.seller, 'شركة المثال');
    expect(invoice.lines.single.amount, 10);
    expect(invoice.date, isNull);
    expect(invoice.problems, isEmpty);
  });

  test('a PDF is sent as a document', () async {
    late Map body;
    final api = InvoiceApi(
      client: MockClient((request) async {
        body = jsonDecode(request.body) as Map;
        return _reply({}, 500);
      }),
    );
    final pdf = InvoiceFile.checked('a.pdf', Uint8List(1));
    await expectLater(
      api.read(pdf, apiKey: 'test'),
      throwsA(isA<ReadException>()),
    );
    expect(body['messages'][0]['content'][0]['type'], 'document');
  });

  test('problems are explained in plain words', () async {
    expect(await _errorFrom(_reply({}, 401)), contains('not accepted'));
    expect(await _errorFrom(_reply({}, 429)), contains('limit'));
    expect(await _errorFrom(_reply({}, 529)), contains('busy'));
    expect(
      await _errorFrom(_reply({'stop_reason': 'refusal', 'content': []})),
      contains('declined'),
    );
    expect(
      await _errorFrom(_reply({'stop_reason': 'max_tokens', 'content': []})),
      contains('too long'),
    );
    expect(
      await _errorFrom(http.Response('<html>', 200)),
      contains('could not be read'),
    );
  });

  test('the wrong type or size is stopped before sending', () {
    expect(
      () => InvoiceFile.checked('a.docx', Uint8List(1)),
      throwsA(isA<ReadException>()),
    );
    expect(
      () => InvoiceFile.checked('a.jpg', Uint8List(6 * 1024 * 1024)),
      throwsA(isA<ReadException>()),
    );
  });
}
