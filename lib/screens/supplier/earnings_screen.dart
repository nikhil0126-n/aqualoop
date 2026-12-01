import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  bool isRefreshing = false;

  static const List<String> dayLabels = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  List<Order> get deliveredOrders =>
      supplierOrders.where((order) => order.isDelivered).toList();

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Earnings for each of the last seven days, oldest first.
  List<double> weeklyAmounts() {
    final now = DateTime.now();
    final amounts = List<double>.filled(7, 0);
    for (final order in deliveredOrders) {
      for (int i = 0; i < 7; i++) {
        final day = now.subtract(Duration(days: 6 - i));
        if (sameDay(order.date, day)) {
          amounts[i] += orderEarning(order);
          break;
        }
      }
    }
    return amounts;
  }

  List<String> weekdayLabels() {
    final now = DateTime.now();
    return List<String>.generate(
      7,
      (i) => dayLabels[now.subtract(Duration(days: 6 - i)).weekday - 1],
    );
  }

  Future<void> refresh() async {
    setState(() => isRefreshing = true);
    await loadOrders();
    if (mounted) setState(() => isRefreshing = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Earnings updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amounts = weeklyAmounts();
    final labels = weekdayLabels();
    final today = amounts.isEmpty ? 0.0 : amounts.last;
    final weekly = amounts.fold<double>(0, (sum, value) => sum + value);
    final lifetime = sumEarnings(supplierOrders);
    final deliveredCount = deliveredOrders.length;
    final inProgress = supplierOrders
        .where((o) => !o.isDelivered)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildHeroCard(lifetime),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: summaryCard(
                    'Today',
                    '₹${today.toStringAsFixed(0)}',
                    Icons.today_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: summaryCard(
                    'This Week',
                    '₹${weekly.toStringAsFixed(0)}',
                    Icons.date_range_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: summaryCard(
                    'In Progress',
                    '$inProgress',
                    Icons.local_shipping_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            buildBarChart(amounts, labels, weekly),
            const SizedBox(height: 24),
            const Text(
              'Earnings Breakdown',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            buildBreakdownCard(deliveredCount),
            const SizedBox(height: 24),
            CustomButton(
              label: 'REFRESH EARNINGS',
              icon: Icons.refresh,
              isLoading: isRefreshing,
              onPressed: refresh,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget buildHeroCard(double lifetime) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.supplierDark, AppColors.supplierPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Earnings',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'All Time',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '₹${lifetime.toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lifetime earnings from completed deliveries',
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget buildBarChart(
    List<double> amounts,
    List<String> labels,
    double weekly,
  ) {
    double maxAmount = 0;
    for (final value in amounts) {
      if (value > maxAmount) maxAmount = value;
    }
    if (maxAmount <= 0) maxAmount = 1;

    List<Widget> bars = [];
    for (int i = 0; i < amounts.length; i++) {
      final amount = amounts[i];
      final barHeight = (amount / maxAmount) * 115 + 12;
      bars.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 9.5, color: AppColors.grey),
            ),
            const SizedBox(height: 6),
            Container(
              width: 26,
              height: barHeight,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.supplierPrimary, AppColors.supplierDark],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              labels[i],
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.grey,
              ),
            ),
          ],
        ),
      );
    }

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Weekly Earnings',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                '₹${weekly.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.supplierDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: bars,
          ),
        ],
      ),
    );
  }

  Widget buildBreakdownCard(int deliveredCount) {
    final pending = supplierOrders.where((o) => !o.isDelivered).toList();
    final pendingAmount = pending.fold<double>(
      0,
      (sum, order) => sum + deliveryChargeFor(orderSubtotal(order)),
    );
    final earned = sumEarnings(supplierOrders.where((o) => o.isDelivered));
    final breakdown = <Map<String, dynamic>>[
      {
        'icon': Icons.local_shipping,
        'title': 'Delivery Charges',
        'subtitle': '$deliveredCount completed deliveries',
        'amount': earned,
      },
      {
        'icon': Icons.pending_actions,
        'title': 'Awaiting Completion',
        'subtitle': '${pending.length} active deliveries',
        'amount': pendingAmount,
      },
    ];

    List<Widget> rows = [];
    for (int i = 0; i < breakdown.length; i++) {
      if (i > 0) rows.add(const Divider(height: 26));
      rows.add(breakdownRow(breakdown[i]));
    }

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
        children: rows,
      ),
    );
  }

  Widget breakdownRow(Map<String, dynamic> item) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.supplierLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item['icon'], color: AppColors.supplierPrimary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item['title']}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                '${item['subtitle']}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        Text(
          '₹${(item['amount'] as double).toStringAsFixed(0)}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.supplierDark,
          ),
        ),
      ],
    );
  }

  Widget summaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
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
          Icon(icon, size: 20, color: AppColors.supplierPrimary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.supplierDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
