import 'product.dart';

class CartLine {
  const CartLine(this.product, this.quantity);

  static const maxQuantity = 99;
  final Product product;
  final int quantity;

  int get subtotal => product.cents * quantity;

  factory CartLine.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    final quantity = json['quantity'];
    if (product is! Map<String, dynamic> ||
        quantity is! int ||
        quantity < 1 ||
        quantity > maxQuantity) {
      throw const FormatException('Invalid cart line');
    }
    return CartLine(Product.fromJson(product), quantity);
  }

  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'quantity': quantity,
  };
}
