class Product {
  final int id;
  final String name;
  final String image;
  final double price;
  final String description;
  final String category;
  final double rating;
  final int reviewCount;
  bool isFavorite;

  Product({
    required this.id,
    required this.name,
    required this.image,
    required this.price,
    required this.description,
    required this.category,
    required this.rating,
    required this.reviewCount,
    this.isFavorite = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'price': price,
      'description': description,
      'category': category,
      'rating': rating,
      'reviewCount': reviewCount,
      'isFavorite': isFavorite,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'],
      image: json['image'],
      price: (json['price'] as num).toDouble(),
      description: json['description'],
      category: json['category'],
      rating: (json['rating'] as num).toDouble(),
      reviewCount: json['reviewCount'],
      isFavorite: json['isFavorite'] ?? false,
    );
  }
}
