num _num(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

class Product {
  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.description,
    this.category,
    this.imageUrl,
    this.baseLabel,
  });

  final String id;
  final String name;
  final num price;
  final int stock;
  final String? description;
  final String? category;
  final String? imageUrl;
  final String? baseLabel;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: '${j['id']}',
        name: j['name'] ?? '',
        price: _num(j['price']),
        stock: _num(j['stock']).toInt(),
        description: j['description'],
        category: j['category'],
        imageUrl: j['image_url'],
        baseLabel: j['base_label'],
      );
}

class Variant {
  Variant({
    required this.id,
    required this.label,
    required this.price,
    required this.stock,
    this.isBase = false,
  });

  /// Ana ürün 'base' kimliğiyle varyant listesinin başına eklenir (sitedeki gibi).
  final String id;
  final String label;
  final num price;
  final int stock;
  final bool isBase;

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
        id: '${j['id']}',
        label: j['label'] ?? '',
        price: _num(j['price']),
        stock: _num(j['stock']).toInt(),
      );

  factory Variant.base(Product p) => Variant(
        id: 'base',
        label: p.baseLabel ?? 'Standart',
        price: p.price,
        stock: p.stock,
        isBase: true,
      );
}

class Slide {
  Slide({
    required this.id,
    this.title,
    this.description,
    this.badge,
    this.discountText,
    this.productId,
  });

  final String id;
  final String? title;
  final String? description;
  final String? badge;
  final String? discountText;
  final String? productId;

  factory Slide.fromJson(Map<String, dynamic> j) => Slide(
        id: '${j['id']}',
        title: j['title'],
        description: j['description'],
        badge: j['badge'],
        discountText: j['discount_text'],
        productId: j['product_id']?.toString(),
      );
}

/// İndirim oranı sadece ana üründe (base) geçerli, sitedeki kuralla aynı.
num discountedPrice(num price, num? rate) =>
    rate == null || rate <= 0 ? price : price * (1 - rate / 100);
