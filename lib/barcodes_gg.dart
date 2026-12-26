/// Client for the [Barcodes.gg](https://barcodes.gg) API, and offline functions
/// for UPC, EAN and GTIN codes.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// The API answered with an error, or no usable answer came.
class BarcodesGgException implements Exception {
  /// Creates an exception with the HTTP [status] and the text of the API.
  BarcodesGgException(this.message, this.status, [this.retryAfter]);

  /// The text of the API or of the network error.
  final String message;

  /// HTTP status, or 0 when no answer came.
  final int status;

  /// Time to wait after a 429 or 503.
  final Duration? retryAfter;

  @override
  String toString() => 'BarcodesGgException: $message (status $status)';
}

/// Client for the Barcodes.gg API. Each method returns the decoded JSON.
class BarcodesGg {
  /// [token] is an API token from https://barcodes.gg.
  BarcodesGg(this._token, {http.Client? httpClient, this.timeout = const Duration(seconds: 60)})
      : _http = httpClient ?? http.Client();

  final String _token;
  final http.Client _http;

  /// The longest time to wait for one answer.
  final Duration timeout;

  /// The product and the size of a UPC, EAN or GTIN: the keys `product` and `barcode`.
  ///
  /// Null when the API has no product for it. Such an answer costs no call.
  Future<Map<String, dynamic>?> barcode(String code) => get(['v2', 'barcode', 'lookup', code], {'fields': '*'});

  /// The products of a style code (SKU) such as `DD1391-100`.
  Future<List<Map<String, dynamic>>> styleCode(String styleCode) async {
    final answer = await get(['v2', 'product', 'lookup', 'sku', styleCode]);
    return [...?(answer?['results'] as List?)?.cast<Map<String, dynamic>>()];
  }

  /// Resale prices of all sizes of a style code, or null when there are none.
  ///
  /// For example `{'sites': 'stockx,alias', 'currency': 'EUR'}`.
  Future<Map<String, dynamic>?> prices(String styleCode, [Map<String, String> query = const {}]) async =>
      (await get(['v2', 'prices', styleCode], query))?['results'] as Map<String, dynamic>?;

  /// Resale prices of the one size that a barcode names, or null when there are none.
  Future<Map<String, dynamic>?> pricesByBarcode(String code, [Map<String, String> query = const {}]) async =>
      (await get(['v2', 'prices', 'barcode', code], query))?['results'] as Map<String, dynamic>?;

  /// Sold listings of eBay: the keys `summary` and `results`. Send `q`, `barcode` or `style_code`.
  ///
  /// For example `{'q': 'lego 75192', 'site': 'de', 'condition': 'new', 'days': '30'}`.
  Future<Map<String, dynamic>?> sold(Map<String, String> query) => get(['v2', 'prices', 'sold'], query);

  /// Any GET endpoint of https://barcodes.gg/openapi.json, as path segments. Null when the API has no result.
  Future<Map<String, dynamic>?> get(List<String> path, [Map<String, String> query = const {}]) async {
    final uri = Uri(
      scheme: 'https',
      host: 'barcodes.gg',
      pathSegments: ['api', ...path],
      queryParameters: query.isEmpty ? null : query,
    );
    final http.Response response;
    try {
      response = await _http.get(uri, headers: {
        'Authorization': 'Bearer $_token',
        'Accept': 'application/json',
      }).timeout(timeout);
    } on http.ClientException catch (e) {
      throw BarcodesGgException(e.message, 0);
    } on TimeoutException {
      throw BarcodesGgException('No answer after ${timeout.inSeconds} seconds', 0);
    }
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }
    if (response.statusCode != 200 || data is! Map<String, dynamic>) {
      final seconds = int.tryParse(response.headers['retry-after'] ?? '');
      throw BarcodesGgException(
        data is Map && data['message'] is String ? data['message'] as String : 'HTTP ${response.statusCode}',
        response.statusCode,
        seconds == null ? null : Duration(seconds: seconds),
      );
    }
    return data['error'] == true ? null : data;
  }

  /// Closes the HTTP connections.
  void close() => _http.close();
}

/// Offline functions for UPC, EAN and GTIN codes. They need no account and send no request.
abstract final class Gtin {
  static final _digits = RegExp(r'^[0-9]+$');

  /// The check digit for a code without its last digit, or null when the text is not a row of digits.
  static int? checkDigit(String digits) {
    if (!_digits.hasMatch(digits)) return null;
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      sum += int.parse(digits[digits.length - 1 - i]) * (i.isEven ? 3 : 1);
    }
    return (10 - sum % 10) % 10;
  }

  /// True for 8, 12, 13 or 14 digits with a correct check digit. It does not prove that a product exists.
  static bool isValid(String code) =>
      const {8, 12, 13, 14}.contains(code.length) &&
      _digits.hasMatch(code) &&
      checkDigit(code.substring(0, code.length - 1)) == int.parse(code[code.length - 1]);

  /// A valid code with zeros in front until it has 14 digits, or null.
  ///
  /// A UPC with 12 digits and the same code as an EAN with 13 digits give one result,
  /// so it is a good database key.
  static String? toGtin14(String code) => isValid(code) ? code.padLeft(14, '0') : null;
}
