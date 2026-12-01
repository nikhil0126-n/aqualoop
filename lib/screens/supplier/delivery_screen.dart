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