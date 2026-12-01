class Product {
  /// Firestore document id ("" for products not yet saved).
  final String docId;
  final int id;
  final String name;
  final String description;
  final double price;
  final String image;
  final int stock;
  final String category;
  final double rating;

  Product({
    this.docId = '',
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    required this.stock,
    this.category = '',
    this.rating = 0,
  });

  /// Builds a product from a `products/{id}` document.
  ///
  /// `id` is a Firestore auto-increment style number stored in the document
  /// (or generated from the doc id) so the UI keeps its int ids.
  factory Product.fromFirestore(String docId, Map<String, dynamic> data) {
    return Product(
      docId: docId,
      id: (data['id'] as num?)?.toInt() ?? _hashId(docId),
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      image: data['image'] as String? ?? '',
      stock: (data['stock'] as num?)?.toInt() ?? 0,
      category: data['category'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'image': image,
        'stock': stock,
        'category': category,
        'rating': rating,
      };

  /// Stable positive int derived from the document id, used when the
  /// `id` field is missing.
  static int _hashId(String docId) {
    var hash = 0;
    for (final code in docId.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Product copyWith({
    String? docId,
    int? id,
    String? name,
    String? description,
    double? price,
    String? image,
    int? stock,
    String? category,
    double? rating,
  }) {
    return Product(
      docId: docId ?? this.docId,
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      image: image ?? this.image,
      stock: stock ?? this.stock,
      category: category ?? this.category,
      rating: rating ?? this.rating,
    );
  }
}
