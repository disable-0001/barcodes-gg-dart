# Barcode lookup, sneaker prices and eBay sold prices for Dart and Flutter

A small package for the [Barcodes.gg](https://barcodes.gg) API. It runs on every Dart and Flutter platform and needs only `package:http`.

- **Barcode lookup:** from a UPC, EAN or GTIN to the sneaker or streetwear item, its style code and its size.
- **Resale prices per size:** StockX, Alias (GOAT), eBay and ten other marketplaces.
- **eBay sold prices:** what any product sold for on 16 eBay sites, with the median, the units sold and the sell-through.
- **Offline functions:** check digit, GTIN validation and GTIN-14 as a database key. They need no account and send no request.

We run the API, and this package is ours.

```sh
dart pub add barcodes_gg      # or: flutter pub add barcodes_gg
```

## Validate a UPC, EAN or GTIN (offline)

```dart
import 'package:barcodes_gg/barcodes_gg.dart';

Gtin.isValid('194182854817');      // true
Gtin.checkDigit('400638133393');   // 1
Gtin.toGtin14('194182854817');     // '00194182854817'
```

Keep a barcode as text, never as a number. A number loses the zeros at the front of a UPC.

## Look up a scanned barcode

Make an account on [barcodes.gg](https://barcodes.gg/pricing) and create an API token. A new account has 250 test calls for 7 days, without a payment method.

This package does not use the camera. A scanner package gives you the text of the barcode, and this package gives you the product:

```dart
final client = BarcodesGg(token);

Future<void> onScan(String code) async {
  if (!Gtin.isValid(code)) return;             // a bad read: scan again, no call
  final item = await client.barcode(code);
  if (item == null) return;                    // no product for this barcode, no cost
  print('${item['product']['product_name']}, US ${item['barcode']['product_size']['us']}');
  // Nike Dunk Low Retro White Black Panda, US 7
}
```

**Do not put your token in a published app.** Everybody can read it from the app file. Send the barcode to your own server and call the API there.

## Prices per size

```dart
final prices = await client.prices('DD1391-100', {'sites': 'stockx,alias', 'currency': 'EUR'});

for (final site in prices?['sites'] ?? const []) {
  for (final size in site['sizes']) {
    print('${site['site']} US ${size['us']}: ${size['price'] ?? size['ask']} ${site['currency']}');   // Alias uses the key "ask"
  }
}
```

`client.pricesByBarcode(code)` returns only the size that the barcode names. This is useful after a scan of a shoe box.

## eBay sold prices

The search works for every product on eBay, not only for sneakers. You need no eBay developer account.

```dart
final sold = await client.sold({'q': 'lego 75192', 'site': 'de', 'condition': 'new', 'min_price': '400', 'days': '30'});
print('${sold?['summary']['median']} ${sold?['summary']['currency']}, ${sold?['summary']['units_sold']} units sold');
```

The parameters are in the [documentation of the sold search](https://barcodes.gg/guide/docs/api-instructions/sold-search/).
`client.get(['v2', 'prices', 'history', 'DD1391-100'], {'days': '90'})` calls each GET endpoint of the [OpenAPI file](https://barcodes.gg/openapi.json).

## Errors

A method returns `null` or an empty list when the API has no result. For every other problem it throws `BarcodesGgException` with the HTTP `status`:

| Status | Meaning |
|---|---|
| 401, 403 | The token is wrong, or it does not have the ability for this endpoint |
| 422 | A parameter is not valid |
| 429 | Too many requests. Wait for `retryAfter` |
| 503 | The source did not answer. Try again later |
| 0 | No answer came, for example after a timeout |

## Other languages

[Go](https://github.com/disable-0001/barcodes-gg-go), [PHP](https://github.com/disable-0001/barcodes-gg-php), [Ruby](https://github.com/disable-0001/barcodes-gg-ruby), [Rust](https://github.com/disable-0001/barcodes-gg-rust), [TypeScript](https://github.com/Murked/barcodes-js-sdk), [Python and Node.js examples](https://github.com/disable-0001/ebay-sold-prices-api), [MCP server for Claude, ChatGPT and Cursor](https://github.com/disable-0001/barcodes-gg-mcp).

MIT license. The marketplace names belong to their owners. Barcodes.gg is not connected to them.
