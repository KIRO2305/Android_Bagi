import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/delivery.dart';

class DeliveryApi {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8765',
  );
  Future<Object?> request(String path, [Map<String, dynamic>? data]) async {
    final uri = Uri.parse('$base$path');
    final response =
        await (data == null
                ? http.get(uri)
                : http.post(
                    uri,
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode(data),
                  ))
            .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Server ${response.statusCode}: ${response.body}');
    }
    return jsonDecode(response.body);
  }

  Future<List<Delivery>> load() async {
    final payload = await request('/orders');
    if (payload is! List) throw const FormatException('Expected an order list');
    return payload
        .map((e) {
          if (e is! Map<String, dynamic>) {
            throw const FormatException('Invalid order object');
          }
          return Delivery.fromJson(e);
        })
        .toList(growable: false);
  }
}
