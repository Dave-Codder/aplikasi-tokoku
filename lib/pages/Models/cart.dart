import 'package:tokoku_app/pages/Models/product.dart';

class CartItem {
  final int id;
  final int userId;
  final int productId;
  final int quantity;
  final String createdAt;
  final String updatedAt;
  final Product product;

  CartItem({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.createdAt,
    required this.updatedAt,
    required this.product,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    print('Parsing CartItem: $json'); // Debug log
    Map<String, dynamic> productJson = json['product'] ?? {};
    if (!productJson.containsKey('couriers')) {
      productJson['couriers'] = []; // Force empty list if missing
    }
    return CartItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id']?.toString() ?? '') ?? 0,
      productId: json['product_id'] is int ? json['product_id'] : int.tryParse(json['product_id']?.toString() ?? '') ?? 0,
      quantity: json['quantity'] is int ? json['quantity'] : int.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      product: Product.fromJson(productJson),
    );
  }
}