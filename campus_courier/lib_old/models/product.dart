class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
  });

  final int id;
  final String title;
  final double price;
  final String category;
  final String description;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  int get cents => (price * 100).round();

  factory Product.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final rawPrice = json['price'];
    if (id is! int ||
        id <= 0 ||
        title is! String ||
        title.trim().isEmpty ||
        rawPrice is! num ||
        !rawPrice.isFinite ||
        rawPrice < 0 ||
        rawPrice > 1000000) {
      throw const FormatException('Invalid product id, title or price');
    }
    final stats = json['rating'];
    final rate = stats is Map ? stats['rate'] : null;
    final count = stats is Map ? stats['count'] : null;
    final image = Uri.tryParse(json['image']?.toString() ?? '');
    return Product(
      id: id,
      title: title.trim(),
      price: (json['price'] as num).toDouble(),
      category: json['category']?.toString().trim() ?? 'other',
      description: json['description']?.toString().trim() ?? '',
      imageUrl:
          image != null && image.scheme == 'https' && image.host.isNotEmpty
          ? image.toString()
          : '',
      rating: rate is num && rate.isFinite ? rate.clamp(0, 5).toDouble() : 0,
      reviewCount: count is int && count > 0 ? count : 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'category': category,
    'description': description,
    'image': imageUrl,
    'rating': {'rate': rating, 'count': reviewCount},
  };
}

String usd(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';
