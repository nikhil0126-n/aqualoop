import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/supplier.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/services/launch_helpers.dart';
import 'package:aqualoops_app/widgets/status_chip.dart';

import 'package:aqualoops_app/screens/admin/add_supplier_screen.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final searchController = TextEditingController();
  String searchText = '';
  String filter = 'All';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    // Supplier list lives in Firestore (app_data.suppliers).
    loadSuppliers().then((_) {
      if (mounted) setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  int countFor(String value) {
    if (value == 'Active') {
      int count = 0;
      for (Supplier supplier in suppliers) {
        if (supplier.available) {
          count = count + 1;
        }
      }
      return count;
    }
    if (value == 'Inactive') {
      int count = 0;
      for (Supplier supplier in suppliers) {
        if (!supplier.available) {
          count = count + 1;
        }
      }
      return count;
    }
    return suppliers.length;
  }

  Future<void> addSupplier() async {
    Supplier? newSupplier = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddSupplierScreen()),
    );
    if (newSupplier == null || !mounted) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${newSupplier.name} added to your team')),
    );
  }

  Future<void> editSupplier(Supplier supplier) async {
    final updated = await Navigator.push<Supplier>(
      context,
      MaterialPageRoute(
        builder: (context) => AddSupplierScreen(supplier: supplier),
      ),
    );
    if (!mounted) return;
    await loadSuppliers();
    if (!mounted) return;
    setState(() {});
    if (updated != null) _toast('${updated.name} updated');
  }

  Future<void> _deleteSupplier(Supplier supplier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete supplier?'),
        content: Text(
          '${supplier.name} will be removed from the supplier list and '
          'their login will be blocked. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteSupplier(supplier.id);
    } catch (error) {
      _toast('Could not delete supplier: $error');
      return;
    }
    if (!mounted) return;
    await loadSuppliers();
    if (!mounted) return;
    setState(() {});
    _toast('${supplier.name} deleted');
  }

  void openDetails(Supplier supplier) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            // Build the rows of the sheet first, one by one.
            List<Widget> sheetChildren = [];

            // Grabber
            sheetChildren.add(
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            );
            sheetChildren.add(const SizedBox(height: 18));

            sheetChildren.add(
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.adminPrimary.withValues(
                      alpha: 0.12,
                    ),
                    child: Text(
                      supplier.name.isNotEmpty
                          ? supplier.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: AppColors.adminPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supplier.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          supplier.route,
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(label: supplier.available ? 'Active' : 'Inactive'),
                ],
              ),
            );
            sheetChildren.add(const SizedBox(height: 18));

            sheetChildren.add(infoRow(Icons.phone_outlined, supplier.phone));
            if (supplier.email.isNotEmpty) {
              sheetChildren.add(infoRow(Icons.email_outlined, supplier.email));
            }
            final supplierEarnings = earningsForSupplier(supplier);
            if (supplier.vehicle.isNotEmpty) {
              sheetChildren.add(
                infoRow(
                  Icons.directions_bike_outlined,
                  '${supplier.vehicle} · ${supplierEarnings > 0 ? '₹${supplierEarnings.toStringAsFixed(0)} earned' : 'No earnings yet'}',
                ),
              );
            } else if (supplierEarnings > 0) {
              sheetChildren.add(
                infoRow(
                  Icons.currency_rupee,
                  '₹${supplierEarnings.toStringAsFixed(0)} earned',
                ),
              );
            }

            sheetChildren.add(const SizedBox(height: 6));

            sheetChildren.add(
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: supplier.available,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.adminPrimary,
                title: const Text(
                  'Available for deliveries',
                  style: TextStyle(fontSize: 14),
                ),
                onChanged: (value) {
                  final previous = supplier.available;
                  final messenger = ScaffoldMessenger.of(context);
                  setSheetState(() => supplier.available = value);
                  // Persist availability to Firestore.
                  updateSupplier(supplier).then((_) {
                    if (mounted) setState(() {});
                  }).catchError((Object error) {
                    setSheetState(() => supplier.available = previous);
                    messenger.showSnackBar(
                      SnackBar(content: Text('Could not save: $error')),
                    );
                  });
                  setState(() {});
                },
              ),
            );
            sheetChildren.add(const SizedBox(height: 10));

            sheetChildren.add(
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.adminPrimary,
                        side: const BorderSide(color: AppColors.adminPrimary),
                        minimumSize: const Size(0, 48),
                      ),

                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        editSupplier(supplier);
                      },
                      
                      icon: const Icon(Icons.call, size: 18),
                      label: const Text('Call'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        if (supplier.phone.isEmpty) {
                          _toast('No phone number saved for ${supplier.name}');
                          return;
                        }
                        final opened = await LaunchHelpers.call(supplier.phone);
                        if (!opened && context.mounted) {
                          _toast('No dialer available on this device');
                        }

                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        minimumSize: const Size(0, 48),
                      ),

                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },

                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('Message'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        if (supplier.phone.isEmpty) {
                          _toast('No phone number saved for ${supplier.name}');
                          return;
                        }
                        final opened = await LaunchHelpers.sms(supplier.phone);
                        if (!opened && context.mounted) {
                          _toast('No messaging app available on this device');
                        }
                      },
                    ),
                  ),
                ],
              ),
            );

            sheetChildren.add(const SizedBox(height: 12));

            sheetChildren.add(
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.adminPrimary,
                        side: const BorderSide(color: AppColors.adminPrimary),
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        editSupplier(supplier);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                      onPressed: () {
                        Navigator.pop(sheetContext);

                        _deleteSupplier(supplier);
                      },
                    ),
                  ),
                ],
              ),
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sheetChildren,
              ),
            );
          },
        );
      },
    );
  }

  Widget infoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.adminPrimary),
          const SizedBox(width: 10),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The suppliers that match the filter and the search text.
    List<Supplier> list = [];
    String query = searchText.toLowerCase();
    for (Supplier supplier in suppliers) {
      bool matchesFilter =
          filter == 'All' ||
          (filter == 'Active' && supplier.available) ||
          (filter == 'Inactive' && !supplier.available);
      bool matchesSearch =
          query.isEmpty ||
          supplier.name.toLowerCase().contains(query) ||
          supplier.route.toLowerCase().contains(query) ||
          supplier.phone.contains(query);
      if (matchesFilter && matchesSearch) {
        list.add(supplier);
      }
    }

    // Build the filter chips first.
    List<String> filterValues = ['All', 'Active', 'Inactive'];
    List<Widget> filterChips = [];
    for (int i = 0; i < filterValues.length; i++) {
      String value = filterValues[i];
      filterChips.add(
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text('$value  ${countFor(value)}'),
            selected: filter == value,
            selectedColor: AppColors.adminPrimary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: filter == value ? Colors.white : AppColors.grey,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            onSelected: (_) => setState(() => filter = value),
          ),
        ),
      );
    }

    // The little X button of the search field.
    Widget? clearSuffix;
    if (searchText.isNotEmpty) {
      clearSuffix = IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          searchController.clear();
          setState(() => searchText = '');
        },
      );
    }

    // Either the empty message or the list of suppliers.
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (list.isEmpty) {
      body = const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_search_outlined, size: 54, color: AppColors.grey),
            SizedBox(height: 12),
            Text(
              'No suppliers found',
              style: TextStyle(color: AppColors.grey, fontSize: 15),
            ),
            SizedBox(height: 4),
            Text(
              'Try a different search or filter',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ),
      );
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final supplier = list[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.adminPrimary.withValues(alpha: 0.12),
                child: Text(
                  supplier.name.isNotEmpty
                      ? supplier.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: AppColors.adminPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                supplier.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                '${supplier.route}\n₹${earningsForSupplier(supplier).toStringAsFixed(0)} earned',
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              isThreeLine: true,
              trailing: StatusChip(
                label: supplier.available ? 'Active' : 'Inactive',
              ),
              onTap: () => openDetails(supplier),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: const Text('Suppliers'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'admin-suppliers-add',
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Supplier'),
        onPressed: addSupplier,
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
            child: TextField(
              controller: searchController,
              onChanged: (value) => setState(() => searchText = value),
              decoration: InputDecoration(
                hintText: 'Search name, route or phone...',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                suffixIcon: clearSuffix,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          // Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Row(children: filterChips),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
