import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:invoice_reader/invoice_api.dart';
import 'package:invoice_reader/main.dart';

void main() {
  // The default test font is much wider than the real one.
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
        'material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium']) {
      final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  for (final size in const [Size(1200, 1000), Size(390, 844)]) {
    testWidgets('the sample opens without a request at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = InvoiceApi(
        client: MockClient((_) async => fail('The sample made a request')),
      );
      await tester.pumpWidget(InvoiceReaderApp(api: api));
      await tester.runAsync(() async {
        await tester.tap(find.text('See a sample'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();

      expect(find.textContaining('No AI request was made'), findsOneWidget);
      expect(find.textContaining('45 x 12 is 540'), findsOneWidget);
      expect(find.text('NV-1042'), findsOneWidget);
      // Every column is on the screen without scrolling sideways.
      expect(
        tester.getTopRight(find.text('Amount')).dx,
        lessThanOrEqualTo(size.width),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
