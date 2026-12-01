import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/services/firebase_errors.dart';
import 'package:aqualoops_app/services/launch_helpers.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

/// Shared status vocabulary. "Pending" is an old demo status treated as Placed.
const List<String> orderSteps = <String>[
  'Placed',
  'Accepted',
  'Packed',
  'Out for Delivery',
  'Delivered',
];

class OrderDetails extends StatefulWidget {
  /// The real Firestore-backed order. Screens pass the tapped order here.
  final Order? order;

  const OrderDetails({super.key, this.order});

  @override
  State<OrderDetails> createState() => _OrderDetailsState();
}

class _OrderDetailsState extends State<OrderDetails> {
  late Order? order;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    // The named route has no arguments, so fall back to the newest order.
    order = widget.order ?? (orders.isEmpty ? null : orders.first);
  }

  static int stepIndex(String status) {
    if (status == 'Pending') return 0;
    final index = orderSteps.indexOf(status);
    return index < 0 ? 0 : index;
  }

  String? get nextStatus => order == null ? null : nextOrderStatus(order!.status);

  String get actionLabel {
    switch (nextStatus) {
      case 'Accepted':
        return 'ACCEPT ORDER';
      case 'Packed':
        return 'MARK AS PACKED';
      case 'Out for Delivery':
        return 'START DELIVERY';
      case 'Delivered':
        return 'MARK AS DELIVERED';
      default:
        return 'COMPLETED';
    }
  }

  Future<void> advanceStatus() async {
    final current = order;
    final status = nextStatus;
    if (current == null || status == null || isSaving) return;

    setState(() => isSaving = true);
    final supplierId = currentSupplierKey.isNotEmpty
        ? currentSupplierKey
        : current.supplierId;
    try {
      await updateOrderStatus(
        docId: current.docId,
        status: status,
        supplierId: supplierId,
      );
      await notifyOrderStatus(current, status);
      if (!mounted) return;
      setState(() {
        order = current.copyWith(status: status, supplierId: supplierId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order ${current.id} marked as $status')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyFirestoreError(error))),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> callCustomer() async {
    final phone = order?.customerPhone ?? '';
    if (phone.isEmpty) {
      _toast('No phone number saved for this order');
      return;
    }
    final opened = await LaunchHelpers.call(phone);
    if (!opened) _toast('No dialer available on this device');
  }

  Future<void> openMap() async {
    final address = order?.address ?? '';
    if (address.isEmpty) {
      _toast('No address saved for this order');
      return;
    }
    final opened = await LaunchHelpers.maps(address);
    if (!opened) _toast('Could not open a map app');
  }

  String formattedDate(DateTime date) {
    const months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final month = date.month - 1;
    final safeMonth = month < 0 || month >= months.length ? 0 : month;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[safeMonth]} ${date.year}, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final current = order;
    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No orders yet. Orders placed by customers will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey, fontSize: 15),
            ),
          ),
        ),
      );
    }

    final int currentStep = stepIndex(current.status);

    // Every row of the order items is built first.
    List<Widget> itemChildren = [];
    for (final item in current.items) {
      itemChildren.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.supplierLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: AppColors.supplierPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'x ${item.quantity}  •  ₹${item.product.price.toStringAsFixed(0)} each',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '₹${(item.product.price * item.quantity).toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.supplierDark,
                ),
              ),
            ],
          ),
        ),
      );
    }
    itemChildren.add(const Divider(height: 22));
    itemChildren.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(
            '₹${current.total.toStringAsFixed(0)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.supplierDark,
            ),
          ),
        ],
      ),
    );

    // The button at the bottom depends on the status.
    Widget actionButton;
    if (nextStatus == null) {
      actionButton = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: AppColors.success),
            SizedBox(width: 8),
            Text(
              'Order completed',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    } else {
      actionButton = CustomButton(
        label: actionLabel,
        color: AppColors.supplierPrimary,
        isLoading: isSaving,
        onPressed: advanceStatus,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =====================================
            // ORDER HEADER
            // =====================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        current.id,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      statusChip(current.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 15, color: AppColors.grey),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate(current.date),
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 26),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Order Amount',
                        style: TextStyle(color: AppColors.grey),
                      ),
                      Text(
                        '₹${current.total.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.supplierDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // =====================================
            // CUSTOMER
            // =====================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.supplierLight,
                    child: Icon(
                      Icons.person,
                      color: AppColors.supplierPrimary,