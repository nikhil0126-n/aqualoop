import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/screens/customer/checkout_screen.dart';
import 'package:aqualoops_app/widgets/product_image.dart';

class ProductDetailsScreen extends StatefulWidget {
  /// The full product from the catalogue (Firestore-backed).
  final Product product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int quantity = 1;

  Product get product => widget.product;

  IconData get icon {
    switch (product.category) {
      case '1L':
        return Icons.local_drink;
      case '500ml':
        return Icons.water;
      case '5L':
        return Icons.opacity;
      default:
        return Icons.water_drop;
    }
  }

  void increaseQuantity() {
    setState(() {
      quantity++;
    });
  }

  void decreaseQuantity() {
    if (quantity > 1) {
      setState(() {
        quantity--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalPrice = product.price * quantity;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Product Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Container(
              width: double.infinity,
              height: 280,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFFEFFFFF),
                borderRadius: BorderRadius.circular(25),
              ),
              child: ProductImage(
                url: product.image,
                fallbackIcon: icon,
                iconSize: 150,
                iconColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 25),
            // Product Name
            Text(
              product.name,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Category
            Text(
              product.category,
              style: const TextStyle(color: AppColors.grey, fontSize: 15),
            ),
            const SizedBox(height: 15),
            // Price
            Text(
              '₹${product.price.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 12),
            // Rating (from the product document)
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 22),
                const SizedBox(width: 8),
                Text(
                  '${product.rating.toStringAsFixed(1)} rating',
                  style: const TextStyle(color: AppColors.grey),
                ),
                const SizedBox(width: 12),
                Text(
                  product.stock > 0
                      ? '${product.stock} in stock'
                      : 'Out of stock',
                  style: TextStyle(
                    color: product.stock > 0
                        ? AppColors.success
                        : AppColors.danger,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            // Description
            const Text(
              'Description',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              product.description.isEmpty
                  ? 'Pure and fresh drinking water for your daily needs. '
                      'AquaLoop delivers quality water directly to your doorstep.'
                  : product.description,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 25),
            // Quantity
            const Text(
              'Quantity',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                // Minus
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: IconButton(
                    onPressed: decreaseQuantity,
                    icon: const Icon(Icons.remove),
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 20),
                // Quantity
                Text(
                  '$quantity',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 20),
                // Plus
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    onPressed: increaseQuantity,
                    icon: const Icon(Icons.add),
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            // Total
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFEFFFFF),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '₹${totalPrice.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Add To Cart
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: product.stock <= 0
                    ? null
                    : () {
                        addToCart(product, quantity);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '$quantity × ${product.name} added to cart',
                            ),
                            backgroundColor: AppColors.secondary,
                          ),
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text(
                  'ADD TO CART',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Buy Now
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: product.stock <= 0
                    ? null
                    : () {
                        // Add to cart and go straight to checkout.
                        addToCart(product, quantity);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CheckoutScreen(),
                          ),
                        );
                      },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text(
                  'BUY NOW',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
