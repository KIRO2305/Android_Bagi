import 'package:flutter_test/flutter_test.dart';
import 'package:campus_courier/models/delivery.dart';

void main() {
  Map<String, dynamic> sample(num price) => {
    'id': 'a',
    'address': 'Campus',
    'items': 'Notebook',
    'price': price,
    'status': 'new',
    'worker': '',
    'created': '',
    'finished': '',
    'photo': '',
  };
  test('accept integer and decimal REST price', () {
    expect(Delivery.fromJson(sample(2)).price, 2.0);
    expect(Delivery.fromJson(sample(2.5)).price, 2.5);
  });
  test('reject invalid negative price', () {
    expect(() => Delivery.fromJson(sample(-1)), throwsFormatException);
  });
  test('JSON round trip preserves delivery', () {
    final order = Delivery.fromJson(sample(2));
    expect(Delivery.fromJson(order.toJson()).isAvailable, true);
  });
}
