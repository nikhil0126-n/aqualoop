import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/utils/app_colors.dart';

/// Shows the live status of one order, looked up from Firestore.
class TrackOrderScreen extends StatefulWidget {
  final String orderId;

  const TrackOrderScreen({super.key, this.orderId = ''});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  Order? order;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await loadOrders();
    if (!mounted) return;

    final key = widget.orderId.trim().replaceFirst('#', '');
    Order? found;
    // Only the signed-in customer's orders may be tracked.
    for (final o in myOrders) {
      if (o.id.replaceFirst('#', '') == key || o.docId == key || o.id == key) {
        found = o;
        break;
      }
    }
    setState(() {
      order = found;
      loading = false;
    });
  }

  /// How many of the 5 milestones are done for the current status.
  int _stepIndex(String status) {
    switch (status) {
      case 'Placed':
        return 0;
      case 'Accepted':
        return 1;
      case 'Packed':
        return 2;
      case 'Out for Delivery':
        return 3;
      case 'Delivered':
        return 4;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = order;
    final displayId = widget.orderId.isEmpty ? '' : '#${widget.orderId}';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Track Order',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : current == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Order $displayId not found',
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Order Number
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 55,
                                height: 55,
                                decoration: BoxDecoration(
                                  color: AppColors.lightBlue,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.receipt_long,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Order Number',
                                      style:
                                          TextStyle(color: AppColors.grey),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      current.id,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${current.total.toStringAsFixed(0)} · ${current.paymentMethod}',
                                      style: const TextStyle(
                                        color: AppColors.grey,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 25),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Order Status',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              current.status,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _timeline(current),
                        const SizedBox(height: 20),
                        // Delivery Address
                        const Text(
                          'Delivery Address',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  current.address.isEmpty
                                      ? 'No address provided'
                                      : current.address,
                                  style: const TextStyle(height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (current.items.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          const Text(
                            'Items',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                for (final item in current.items)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${item.product.name} × ${item.quantity}',
                                          ),
                                        ),
                                        Text(
                                          '₹${(item.product.price * item.quantity).toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _timeline(Order current) {
    final reached = _stepIndex(current.status);

    const steps = [
      (title: 'Order Placed', subtitle: 'Your order has been placed', icon: Icons.check),
      (
        title: 'Order Accepted',
        subtitle: 'Supplier accepted your order',
        icon: Icons.check
      ),
      (
        title: 'Preparing',
        subtitle: 'Your order is being packed',
        icon: Icons.check
      ),
      (
        title: 'Out for Delivery',
        subtitle: 'Your order is on the way',
        icon: Icons.local_shipping
      ),
      (title: 'Delivered', subtitle: 'Delivered to your door', icon: Icons.home),
    ];

    return Column(
      children: [
        for (int i = 0; i < steps.length; i++)
          statusItem(
            title: steps[i].title,
            subtitle: i <= reached ? steps[i].subtitle : 'Waiting',
            icon: i <= reached ? steps[i].icon : Icons.radio_button_unchecked,
            completed: i <= reached,
            isFirst: i == 0,
            isLast: i == steps.length - 1,
          ),
      ],
    );
  }

  Widget statusItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool completed,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: completed ? AppColors.primary : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: completed ? Colors.white : Colors.grey,
                size: 22,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 55,
                color: completed ? AppColors.primary : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: completed ? Colors.black : AppColors.grey,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
