import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/services/launch_helpers.dart';
import 'package:aqualoops_app/utils/app_colors.dart';

import 'package:aqualoops_app/screens/auth/login_screen.dart';
import 'package:aqualoops_app/screens/customer/address_screen.dart';
import 'package:aqualoops_app/screens/customer/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    // Sign out of Firebase and clear the local session.
    await AuthService.instance.signOut();
    loggedInUser = null;
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  // One option row in the profile list.
  Widget profileOption(
    IconData icon,
    String title,
    bool danger,
    VoidCallback? onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          icon,
          color: danger ? AppColors.danger : AppColors.primary,
        ),
        title: Text(
          title,
          style: TextStyle(color: danger ? AppColors.danger : AppColors.black),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = loggedInUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.person, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'Guest User',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'user@example.com',
                      style: const TextStyle(color: AppColors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          profileOption(
            Icons.location_on_outlined,
            'Delivery Address',
            false,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddressScreen()),
              );
            },
          ),
          profileOption(Icons.notifications_none, 'Notifications', false, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const NotificationsScreen(),
              ),
            );
          }),
          profileOption(Icons.help_outline, 'Help & Support', false, () {
            _showSupport(context);
          }),
          profileOption(Icons.logout, 'Log Out', true, () => logout(context)),
        ],
      ),
    );
  }

  /// Shows the admin-configured support contacts with real call / email actions.
  void _showSupport(BuildContext context) {
    final phone = (appSettings['supportPhone'] as String?)?.trim() ?? '';
    final email = (appSettings['supportEmail'] as String?)?.trim() ?? '';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Help & Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'We are here to help with your orders and deliveries.',
              style: TextStyle(color: AppColors.grey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            if (phone.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.call, color: AppColors.primary),
                title: Text(phone),
                onTap: () async {
                  Navigator.pop(dialogContext);
                  final opened = await LaunchHelpers.call(phone);
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No dialer available')),
                    );
                  }
                },
              ),
            if (email.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.email_outlined, color: AppColors.primary),
                title: Text(email),
                onTap: () async {
                  Navigator.pop(dialogContext);
                  final opened = await LaunchHelpers.email(
                    email,
                    subject: 'AquaLoop support request',
                  );
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No email app available')),
                    );
                  }
                },
              ),
            if (phone.isEmpty && email.isEmpty)
              const Text(
                'Support contact is not configured yet.',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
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
}
