import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
}

class ProductApi {
  ProductApi(this.client);

  final http.Client client;
  static final endpoint = Uri.https('fakestoreapi.com', '/products');

  Future<List<Product>> fetchProducts() async {
    try {
      final response = await client
          .get(endpoint, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw ApiException('Store unavailable (HTTP ${response.statusCode}).');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! List) throw const FormatException('Expected a product list');
      final products = <int, Product>{};
      for (final item in data.whereType<Map<String, dynamic>>()) {
        try {
          final product = Product.fromJson(item);
          products[product.id] = product;
        } on FormatException {
          // One malformed row must not hide the rest of the catalog.
          continue;
        }
      }
      if (data.isNotEmpty && products.isEmpty) {
        throw const FormatException('No valid products');
      }
      return List.unmodifiable(products.values);
    } on TimeoutException {
      throw const ApiException(
        'The store took more than 10 seconds to respond.',
      );
    } on FormatException {
      throw const ApiException('The store returned unreadable data.');
    } on http.ClientException {
      throw const ApiException('Check your internet connection and try again.');
    }
  }
}
