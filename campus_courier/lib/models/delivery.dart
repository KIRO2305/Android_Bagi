class Delivery {
  const Delivery(
    this.id,
    this.address,
    this.items,
    this.price,
    this.status,
    this.worker,
    this.created,
    this.finished,
    this.photo,
  );
  final String id, address, items, status, worker, created, finished, photo;
  final double price;
  static const courierId = 'demo-courier';
  static const deliveryFee = 1000;
  bool get isDelivered => status == 'delivered';
  bool get isMine => worker == courierId;
  bool get isAvailable => status == 'new';
  bool get isActive => isMine && !isDelivered;

  factory Delivery.fromJson(Map<String, dynamic> j) {
    final rawPrice = j['price'];
    if (rawPrice is! num || !rawPrice.isFinite || rawPrice < 0) {
      throw const FormatException('Invalid delivery price');
    }
    return Delivery(
      j['id'] as String,
      j['address'] as String,
      j['items'] as String,
      (j['price'] as num).toDouble(),
      j['status'] as String,
      j['worker'] as String,
      j['created'] as String,
      j['finished'] as String,
      j['photo'] as String,
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'address': address,
    'items': items,
    'price': price,
    'status': status,
    'worker': worker,
    'created': created,
    'finished': finished,
    'photo': photo,
  };
}
