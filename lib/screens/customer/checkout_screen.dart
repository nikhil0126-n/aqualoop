import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/cart.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/screens/customer/order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // The address is optional — an order can be placed without typing it.
  final addressController = TextEditingController();
  String paymentMethod = 'Cash on Delivery';
  bool placingOrder = false;

  @override
  void initState() {
    super.initState();
    addressController.text = loggedInUser?.address ?? '';
  }

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  Future<void> submitOrder() async {
    if (cartItems.isEmpty) return;

    setState(() {
      placingOrder = true;
    });

    // Copy the cart items into order items.
    List<CartOrderItem> items = [];
    for (CartItem item in cartItems) {
      items.add(CartOrderItem(product: item.product, quantity: item.quantity));
    }

    String orderId;
    try {
      final docId = await placeOrder(
        items: items,
        total: getCartTotal() + deliveryChargeFor(getCartTotal()),
        address: addressController.text.trim(),
        paymentMethod: paymentMethod,
      );
      await clearCart();
      // Success screen shows the human readable number (#AQ1001 -> AQ1001).
      orderId = orders.isNotEmpty
          ? orders.first.id.replaceFirst('#', '')
          : docId;
    } catch (error) {
      if (!mounted) return;
      setState(() => placingOrder = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not place order: $error')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Order placed successfully')));

    // Go to the success screen with the real order number.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OrderSuccessScreen(orderId: orderId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = getCartTotal();
    final deliveryCharge = deliveryChargeFor(subtotal);
    final total = subtotal + deliveryCharge;

    // Show a spinner on the button while the order is being placed.
    Widget buttonChild;
    if (placingOrder) {
      buttonChild = const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
    } else {
      buttonChild = const Text(
        'PLACE ORDER',
        style: TextStyle(fontWeight: FontWeight.bold),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delivery Address',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Delivery address',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            if (loggedInUser?.address.isNotEmpty == true)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      addressController.text = loggedInUser!.address;
                    });
                  },
                  icon: const Icon(Icons.home_outlined, size: 18),
                  label: const Text('Use saved address'),
                ),
              ),
            const SizedBox(height: 15),
            const Text(
              'Payment Method',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    Icon(Icons.money, color: AppColors.primary),
                    const SizedBox(width: 15),
                    const Expanded(
                      child: Text('Cash on Delivery'),
                    ),
                    Icon(Icons.check_circle, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Order Summary',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            summaryRow(
              'Subtotal',
              '$currencySymbol${subtotal.toStringAsFixed(0)}',
            ),
            summaryRow(
              'Delivery',
              '$currencySymbol${deliveryCharge.toStringAsFixed(0)}',
            ),
            const Divider(),
            summaryRow(
              'Total',
              '$currencySymbol${total.toStringAsFixed(0)}',
              bold: true,
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: placingOrder || cartItems.isEmpty
                    ? null
                    : submitOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: buttonChild,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget summaryRow(String title, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: bold ? 18 : 15,
              fontWeight: bold ? FontWeight.bold : null,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 20 : 15,
              fontWeight: bold ? FontWeight.bold : null,
              color: bold ? AppColors.secondary : Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}
