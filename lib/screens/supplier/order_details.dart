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
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current.customerName.isEmpty
                              ? 'Customer'
                              : current.customerName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone,
                              size: 15,
                              color: AppColors.grey,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                current.customerPhone.isEmpty
                                    ? 'Not provided'
                                    : current.customerPhone,
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: AppColors.supplierPrimary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                current.address.isEmpty
                                    ? 'Address not provided'
                                    : current.address,
                                style: const TextStyle(fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Call customer',
                    onPressed: current.customerPhone.isEmpty ? null : callCustomer,
                    icon: const Icon(Icons.call, color: AppColors.success),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // =====================================
            // ITEMS
            // =====================================
            const Text(
              'Order Items',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: itemChildren,
              ),
            ),
            const SizedBox(height: 16),
            // =====================================
            // DELIVERY INSTRUCTIONS
            // =====================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.supplierLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.supplierDark),
                      SizedBox(width: 8),
                      Text(
                        'Delivery Instructions',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    current.deliveryNote.isEmpty
                        ? 'No special instructions for this order.'
                        : current.deliveryNote,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // =====================================
            // DELIVERY ADDRESS (tap to open in maps)
            // =====================================
            InkWell(
              onTap: current.address.isEmpty ? null : openMap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                height: 160,
                decoration: BoxDecoration(
                  color: AppColors.supplierLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.supplierPrimary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.map_outlined,
                      size: 46,
                      color: AppColors.supplierPrimary,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        current.address.isEmpty
                            ? 'No address saved'
                            : current.address,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.navigation_outlined,
                          size: 15,
                          color: AppColors.supplierPrimary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Open in Maps',
                          style: TextStyle(
                            color: AppColors.supplierPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // =====================================
            // STATUS TIMELINE
            // =====================================
            const Text(
              'Order Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
                children: [
                  for (int i = 0; i < orderSteps.length; i++)
                    statusStep(
                      orderSteps[i],
                      stepSubtitle(orderSteps[i]),
                      currentStep > i,
                      currentStep == i,
                      i == orderSteps.length - 1,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // =====================================
            // ACTIONS
            // =====================================
            actionButton,
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String stepSubtitle(String step) {
    switch (step) {
      case 'Placed':
        return 'Order received from the customer';
      case 'Accepted':
        return 'Supplier accepted the order';
      case 'Packed':
        return 'Items packed and ready to go';
      case 'Out for Delivery':
        return 'Order is on the way to the customer';
      default:
        return 'Order handed over to the customer';
    }
  }

  Widget statusChip(String status) {
    Color color;
    if (status == 'Delivered') {
      color = AppColors.success;
    } else if (status == 'Out for Delivery') {
      color = AppColors.supplierPrimary;
    } else {
      color = const Color(0xFFF59E0B);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget statusStep(
    String title,
    String subtitle,
    bool isCompleted,
    bool isActive,
    bool isLast,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? AppColors.supplierPrimary
                    : isActive
                    ? Colors.white
                    : Colors.grey.shade200,
                border: isActive
                    ? Border.all(color: AppColors.supplierPrimary, width: 2)
                    : null,
              ),
              child: Icon(
                isCompleted
                    ? Icons.check
                    : isActive
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: isCompleted ? Colors.white : AppColors.supplierPrimary,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 46,
                color: isCompleted
                    ? AppColors.supplierPrimary
                    : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 7, bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCompleted || isActive ? Colors.black : AppColors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
