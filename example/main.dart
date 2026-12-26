import 'dart:io';

import 'package:barcodes_gg/barcodes_gg.dart';

/// dart run example/main.dart 030888324103
Future<void> main(List<String> args) async {
  final code = args.isEmpty ? '030888324103' : args.first;
  if (!Gtin.isValid(code)) {
    print('$code is not a valid UPC, EAN or GTIN.');
    return;
  }
  final token = Platform.environment['BARCODES_TOKEN'];
  if (token == null) {
    print('$code is valid. Set BARCODES_TOKEN to look it up.');
    return;
  }
  final client = BarcodesGg(token);
  final item = await client.barcode(code);
  if (item == null) {
    print('No product for $code.');
  } else {
    print('${item['product']['product_name']}, US ${item['barcode']['product_size']['us']}');
    final prices = await client.pricesByBarcode(code, {'currency': 'EUR'});
    for (final site in prices?['sites'] ?? const []) {
      for (final size in site['sizes']) {
        print('${site['site']}: ${size['price'] ?? size['ask']} ${site['currency']}');
      }
    }
  }
  client.close();
}
