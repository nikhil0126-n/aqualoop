import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/screens/admin/admin_login_screen.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/services/firebase_errors.dart';
import 'package:aqualoops_app/services/password_vault.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final deliveryChargeController = TextEditingController();
  final freeDeliveryController = TextEditingController();
  final supportEmailController = TextEditingController();
  final supportPhoneController = TextEditingController();
  final storeAddressController = TextEditingController();
  final paymentMethodsController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  bool notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    deliveryChargeController.dispose();
    freeDeliveryController.dispose();
    supportEmailController.dispose();
    supportPhoneController.dispose();
    storeAddressController.dispose();
    paymentMethodsController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final data = await loadSettings();
    if (!mounted) return;
    deliveryChargeController.text = (data['deliveryCharge'] ?? 0).toString();
    freeDeliveryController.text = (data['freeDeliveryAbove'] ?? 0).toString();
    supportEmailController.text = data['supportEmail'] ?? '';
    supportPhoneController.text = data['supportPhone'] ?? '';
    storeAddressController.text = data['storeAddress'] ?? '';
    paymentMethodsController.text = data['paymentMethods'] ?? '';
    setState(() {
      notificationsEnabled = data['notificationsEnabled'] != false;
      isLoading = false;
    });
  }

  Future<void> _save() async {
    final deliveryCharge = double.tryParse(deliveryChargeController.text.trim());
    final freeDelivery = double.tryParse(freeDeliveryController.text.trim());
    if (deliveryCharge == null || deliveryCharge < 0) {
      _message('Enter a valid delivery charge');
      return;
    }
    if (freeDelivery == null || freeDelivery < 0) {
      _message('Enter a valid free-delivery minimum');
      return;
    }

    setState(() => isSaving = true);
    try {
      await saveSettings({
        'deliveryCharge': deliveryCharge,
        'freeDeliveryAbove': freeDelivery,
        'supportEmail': supportEmailController.text.trim(),
        'supportPhone': supportPhoneController.text.trim(),
        'storeAddress': storeAddressController.text.trim(),
        'paymentMethods': paymentMethodsController.text.trim(),
        'notificationsEnabled': notificationsEnabled,
      });
      if (!mounted) return;
      _message('Settings saved');
    } catch (error) {
      if (!mounted) return;
      _message(friendlyFirestoreError(error));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => notificationsEnabled = value);
    try {
      await saveSettings({'notificationsEnabled': value});
    } catch (_) {
      if (!mounted) return;
      setState(() => notificationsEnabled = !value);
      _message('Could not update notifications setting');
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void showStoreInformation() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Store Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${AppConstants.appName} Water Depot'),
            const SizedBox(height: 8),
            Text(
              '${appSettings['storeAddress'] ?? ''}',
              style: const TextStyle(color: AppColors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Support: ${appSettings['supportPhone'] ?? AppConstants.supportPhone}',
              style: const TextStyle(color: AppColors.grey),
            ),
            Text(
              'Email: ${appSettings['supportEmail'] ?? AppConstants.supportEmail}',
              style: const TextStyle(color: AppColors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showDeliveryCharges() {
    final charge = appSettings['deliveryCharge'] ?? 10;
    final freeAbove = appSettings['freeDeliveryAbove'] ?? 299;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delivery Charges'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '₹${charge.toString()} per order',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.adminPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Free delivery above ₹${freeAbove.toString()}',
              style: const TextStyle(color: AppColors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showPaymentMethods() {
    final methods = ((appSettings['paymentMethods'] as String?) ?? '')
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Payment Methods'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final method in methods)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $method'),
              ),
            if (methods.isEmpty)
              const Text(
                'No payment methods configured.',
                style: TextStyle(color: AppColors.grey),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showChangePassword() {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    bool saving = false;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Change Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!AuthService.instance.isAvailable) {
                        Navigator.pop(dialogContext);
                        _message('Connect your Firebase project to change passwords');
                        return;
                      }
                      final password = passwordController.text;
                      if (password.length < 6) {
                        _message('Password must be at least 6 characters');
                        return;
                      }
                      if (password != confirmController.text) {
                        _message('Passwords do not match');
                        return;
                      }
                      setDialogState(() => saving = true);
                      try {
                        await AuthService.instance.changePassword(password);
                        // Keep the OTP reset vault in sync with the new password.
                        final email = loggedInUser?.email ?? '';
                        if (email.isNotEmpty) {
                          await PasswordVault.instance.save(email, password);
                        }
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _message('Password updated');
                      } catch (error) {
                        setDialogState(() => saving = false);
                        _message(friendlyAuthError(error));
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  void confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await AuthService.instance.signOut();
              loggedInUser = null;
              if (!context.mounted) return;
              navigator.pop();
              navigator.pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => const AdminLoginScreen(),
                ),
                (route) => false,
              );
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.grey,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.adminPrimary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.admin_panel_settings,
                          color: AppColors.adminPrimary,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loggedInUser?.name.isNotEmpty == true
                                  ? loggedInUser!.name
                                  : 'Administrator',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              loggedInUser?.email ?? AppConstants.demoAdminEmail,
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
                const SizedBox(height: 20),
                sectionTitle('PREFERENCES'),
                Container(
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: notificationsEnabled,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.adminPrimary,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        secondary: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('Notifications'),
                        subtitle: const Text(
                          'Order and delivery alerts',
                          style: TextStyle(color: AppColors.grey, fontSize: 12),
                        ),
                        onChanged: _toggleNotifications,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                sectionTitle('STORE SETTINGS'),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      TextField(
                        controller: deliveryChargeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Delivery charge (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: freeDeliveryController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Free delivery above (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: supportEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Support email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: supportPhoneController,
                        decoration: const InputDecoration(
                          labelText: 'Support phone',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: storeAddressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Store address',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: paymentMethodsController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Payment methods (comma separated)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: isSaving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.adminPrimary,
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('SAVE CHANGES'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                sectionTitle('GENERAL'),
                Container(
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(
                          Icons.storefront_outlined,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('Store Information'),
                        subtitle: const Text(
                          'Address and contact details',
                          style: TextStyle(color: AppColors.grey, fontSize: 12),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.grey,
                        ),
                        onTap: showStoreInformation,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(
                          Icons.delivery_dining_outlined,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('Delivery Charges'),
                        subtitle: const Text(
                          'Applies per order',
                          style: TextStyle(color: AppColors.grey, fontSize: 12),
                        ),
                        trailing: Text(
                          '₹${(appSettings['deliveryCharge'] ?? 10).toString()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.adminPrimary,
                          ),
                        ),
                        onTap: showDeliveryCharges,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(
                          Icons.payment_outlined,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('Payment Methods'),
                        subtitle: Text(
                          '${((appSettings['paymentMethods'] as String?) ?? '').split(',').where((value) => value.trim().isNotEmpty).length} methods enabled',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.grey,
                        ),
                        onTap: showPaymentMethods,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(
                          Icons.lock_outline,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('Change Password'),
                        subtitle: const Text(
                          'Update your login password',
                          style: TextStyle(color: AppColors.grey, fontSize: 12),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.grey,
                        ),
                        onTap: showChangePassword,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                sectionTitle('ABOUT'),
                Container(
                  decoration: _cardDecoration(),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(
                          Icons.info_outline,
                          color: AppColors.adminPrimary,
                        ),
                        title: const Text('App Version'),
                        trailing: Text(
                          AppConstants.appVersion,
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        leading: const Icon(Icons.logout, color: AppColors.danger),
                        title: const Text(
                          'Logout',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onTap: confirmLogout,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 8,
        offset: const Offset(0, 3),
      ),
    ],
  );
}
