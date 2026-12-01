import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/screens/supplier/order_details.dart';
import 'package:aqualoops_app/utils/app_colors.dart';

class SupplierOrders extends StatefulWidget {
  const SupplierOrders({super.key});

  @override
  State<SupplierOrders> createState() => _SupplierOrdersState();
}

class _SupplierOrdersState extends State<SupplierOrders> {
  final List<String> filters = const [
    'All',
    'New',
    'Accepted',
    'Out for Delivery',
    'Delivered',
  ];

  String selectedFilter = 'All';

  /// Old demo orders used "Pending"; everything new uses the shared
  /// Placed → Accepted → Packed → Out for Delivery → Delivered vocabulary.
  bool matchesFilter(Order order) {
    if (selectedFilter == 'All') return true;
    if (selectedFilter == 'New') {
      return order.status == 'Placed' || order.status == 'Pending';
    }
    return order.status == selectedFilter;
  }

  String itemsSummary(Order order) {
    if (order.items.isEmpty) return 'No items';
    final buffer = StringBuffer();
    for (int i = 0; i < order.items.length && i < 3; i++) {
      if (i > 0) buffer.write(', ');
      buffer.write('${order.items[i].product.name} x ${order.items[i].quantity}');
    }
    if (order.items.length > 3) buffer.write(', +${order.items.length - 3} more');
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders =
        supplierOrders.where((order) => matchesFilter(order)).toList();

    Widget body;
    if (visibleOrders.isEmpty) {
      body = RefreshIndicator(
        onRefresh: loadOrders,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [SizedBox(height: 220, child: emptyOrders())],
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: loadOrders,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          itemCount: visibleOrders.length,
          itemBuilder: (context, index) => orderCard(visibleOrders[index]),
        ),
      );