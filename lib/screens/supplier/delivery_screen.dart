import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/services/firebase_errors.dart';
import 'package:aqualoops_app/services/launch_helpers.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  bool isSaving = false;

  /// Undelivered orders first; the first one is the current stop.
  List<Order> get stops {
    final all = supplierOrders;
    return [
      ...all.where((o) => !o.isDelivered),
      ...all.where((o) => o.isDelivered),
    ];
  }

  Order? get currentOrder {
    for (final order in stops) {
      if (!order.isDelivered) return order;
    }
    return null;
  }

  Future<void> advance(Order order) async {
    if (isSaving) return;
    final status = nextOrderStatus(order.status);
    if (status == null) return;
    setState(() => isSaving = true);
    try {
      await updateOrderStatus(
        docId: order.docId,
        status: status,
        supplierId: currentSupplierKey.isNotEmpty
            ? currentSupplierKey
            : order.supplierId,
      );
      await notifyOrderStatus(order, status);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${order.id} marked as $status')),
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

  Future<void> callCustomer(Order order) async {
    if (order.customerPhone.isEmpty) {
      _toast('No phone number saved for this order');
      return;
    }
    final opened = await LaunchHelpers.call(order.customerPhone);
    if (!opened) _toast('No dialer available on this device');
  }

  Future<void> messageCustomer(Order order) async {
    if (order.customerPhone.isEmpty) {
      _toast('No phone number saved for this order');
      return;
    }
    final opened = await LaunchHelpers.sms(
      order.customerPhone,
      body: 'Hi ${order.customerName}, your ${order.id} delivery update:',
    );
    if (!opened) _toast('No messaging app available on this device');
  }

  Future<void> openMap(Order order) async {
    if (order.address.isEmpty) {
      _toast('No address saved for this order');
      return;
    }
    final opened = await LaunchHelpers.maps(order.address);
    if (!opened) _toast('Could not open a map app');
  }

  @override
  Widget build(BuildContext context) {
    final routeStops = stops;
    final active = currentOrder;

    // Build every child of the column with plain code (no spreads).
    List<Widget> columnChildren = [];
    columnChildren.add(buildHeroCard(active, routeStops));
    columnChildren.add(const SizedBox(height: 20));

    // Delivery route card (tap the active address to open it in maps).
    columnChildren.add(
      InkWell(
        onTap: active == null || active.address.isEmpty
            ? null
            : () => openMap(active),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          height: 210,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade100,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.supplierPrimary.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.navigation,
                size: 52,
                color: AppColors.supplierDark,
              ),
              const SizedBox(height: 10),
              const Text(
                'Delivery route',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.supplierDark,
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  active == null
                      ? 'No active deliveries right now'
                      : (active.address.isEmpty
                          ? 'Address not provided'
                          : active.address),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
                ),
              ),
              if (active != null && active.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.navigation_outlined,
                      size: 14,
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
            ],
          ),
        ),
      ),
    );

    columnChildren.add(const SizedBox(height: 20));
    columnChildren.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Route Stops',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            '${routeStops.length} ${routeStops.length == 1 ? 'stop' : 'stops'}',
            style: const TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ],
      ),
    );
    columnChildren.add(const SizedBox(height: 12));
    if (routeStops.isEmpty) {
      columnChildren.add(
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'Accept an order to start your delivery route.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ),
      );
    } else {
      for (int i = 0; i < routeStops.length; i++) {
        columnChildren.add(buildStopCard(routeStops[i], i + 1, active));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Deliveries'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: columnChildren,
        ),
      ),
    );
  }

  Widget buildHeroCard(Order? active, List<Order> routeStops) {
    final int currentNumber = active == null
        ? 0
        : routeStops.indexOf(active) + 1;
    final bool started = active?.status == 'Out for Delivery';

    return Container(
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
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.supplierPrimary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_shipping,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Active Delivery',
                      style: TextStyle(color: AppColors.grey, fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      active == null
                          ? 'No active order'
                          : 'Stop $currentNumber of ${routeStops.length}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.supplierPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  active == null
                      ? 'Idle'
                      : started
                      ? 'In Progress'
                      : 'Not Started',
                  style: const TextStyle(
                    color: AppColors.supplierDark,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: infoTile(
                  'Customer',
                  active == null || active.customerName.isEmpty
                      ? '—'
                      : active.customerName,
                ),
              ),
              Expanded(
                child: infoTile('Order', active?.id ?? '—'),
              ),
              Expanded(
                child: infoTile('Status', active?.status ?? '—'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          CustomButton(
            label: active == null
                ? 'NO ACTIVE DELIVERY'
                : started
                ? 'COMPLETE STOP'
                : 'START DELIVERY',
            icon: started ? Icons.check_circle_outline : Icons.play_arrow,
            isLoading: isSaving,
            onPressed: active == null ? null : () => advance(active),
          ),
        ],
      ),
    );
  }

  Widget buildStopCard(Order order, int number, Order? active) {
    final bool isDone = order.isDelivered;
    final bool isCurrent = active == order;

    List<Widget> cardChildren = [];
    cardChildren.add(
      Text(
        order.customerName.isEmpty ? 'Customer' : order.customerName,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
    cardChildren.add(const SizedBox(height: 4));
    cardChildren.add(
      Text(
        '${order.id} • ${order.address.isEmpty ? 'Address not provided' : order.address}',
        style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
        maxLines: 2,
      ),
    );
    if (isCurrent) {
      cardChildren.add(const SizedBox(height: 8));
      cardChildren.add(
        Row(
          children: [
            actionButton(Icons.call, () => callCustomer(order)),
            actionButton(Icons.message_outlined, () => messageCustomer(order)),
            actionButton(Icons.navigation_outlined, () => openMap(order)),
          ],
        ),
      );
    }

    List<Widget> rowChildren = [];
    rowChildren.add(stopBadge(number, isDone, isCurrent));
    rowChildren.add(const SizedBox(width: 12));
    rowChildren.add(
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: cardChildren,
        ),
      ),
    );
    if (!isDone && !isCurrent) {
      rowChildren.add(const Icon(Icons.schedule, color: AppColors.grey, size: 22));
    } else if (isCurrent) {
      rowChildren.add(
        const Icon(
          Icons.chevron_right,
          color: AppColors.supplierPrimary,
          size: 24,
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isCurrent
            ? Border.all(color: AppColors.supplierPrimary, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(children: rowChildren),
    );
  }

  Widget stopBadge(int number, bool isDone, bool isCurrent) {
    if (isDone) {
      return const Icon(Icons.check_circle, color: AppColors.success, size: 34);
    }
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrent ? AppColors.supplierPrimary : AppColors.supplierLight,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isCurrent ? Colors.white : AppColors.supplierDark,
        ),
      ),
    );
  }

  Widget actionButton(IconData icon, VoidCallback onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 20, color: AppColors.supplierDark),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
    );
  }

  Widget infoTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.grey, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
