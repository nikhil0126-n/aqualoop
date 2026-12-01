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