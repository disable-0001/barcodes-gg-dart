import 'dart:io';

import 'package:barcodes_gg/barcodes_gg.dart';
import 'package:test/test.dart';

void main() {
  test('GTIN functions', () {
    expect(Gtin.checkDigit('400638133393'), 1);
    expect(Gtin.checkDigit('12x'), isNull);
    expect(Gtin.checkDigit(''), isNull);
    expect(Gtin.isValid('194182854817'), isTrue);
    for (final bad in ['194182854818', '194182854817\n', '12345', '', '19418285481é']) {
      expect(Gtin.isValid(bad), isFalse, reason: bad);
    }
    expect(Gtin.toGtin14('194182854817'), '00194182854817');
    expect(Gtin.toGtin14('0194182854817'), '00194182854817');
    expect(Gtin.toGtin14('1'), isNull);
  });

  // BARCODES_TOKEN=... dart test   (4 calls)
  final token = Platform.environment['BARCODES_TOKEN'];
  test('API', () async {
    final client = BarcodesGg(token!);
    final item = await client.barcode('030888324103');
    expect(item!['product']['product_style_code'], 'DD1391-100');
    expect(item['barcode']['product_size']['us'], '7');
    expect(await client.barcode('000000000000'), isNull);
    expect(await client.styleCode('DD1391-100'), isNotEmpty);
    expect((await client.pricesByBarcode('030888324103', {'fresh': 'cache'}))!['sites'], isNotEmpty);
    final sold = await client.sold({'q': 'lego 75192', 'condition': 'new', 'count': '10'});
    expect(sold!['summary']['median'], greaterThan(0));
    await expectLater(BarcodesGg('wrong').barcode('030888324103'),
        throwsA(isA<BarcodesGgException>().having((e) => e.status, 'status', 401)));
    client.close();
  }, skip: token == null ? 'no BARCODES_TOKEN' : false, timeout: const Timeout(Duration(minutes: 3)));
}
