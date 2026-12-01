import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/services/notification_service.dart';
import 'package:aqualoops_app/utils/app_colors.dart';

/// Notifications of the signed-in user, stored in
/// `users/{uid}/notifications`.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadNotifications().then((_) {
      if (mounted) setState(() => loading = false);
    });
  }

  IconData _iconFor(String type, String title) {
    final lower = '$type $title'.toLowerCase();
    if (lower.contains('deliver')) return Icons.local_shipping;
    if (lower.contains('order')) return Icons.check_circle;
    if (lower.contains('offer') || lower.contains('discount')) {
      return Icons.local_offer;
    }
    if (lower.contains('welcome')) return Icons.water_drop;
    return Icons.notifications_none;
  }

  String _timeLabel(dynamic createdAt) {
    if (createdAt == null) return 'Just now';
    DateTime? when;
    if (createdAt is DateTime) {
      when = createdAt;
    } else {
      try {
        when = (createdAt as dynamic).toDate() as DateTime;
      } catch (_) {
        return 'Just now';
      }
    }
    final diff = DateTime.now().difference(when);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return '${when.day}/${when.month}/${when.year}';
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (notifications.isEmpty) {
      body = const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 60, color: AppColors.grey),
            SizedBox(height: 12),
            Text('No notifications', style: TextStyle(color: AppColors.grey)),
          ],
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: loadNotifications,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final notification = notifications[index];
            final title = '${notification['title'] ?? 'Notification'}';
            final message = '${notification['body'] ?? ''}';
            final read = notification['read'] == true;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: read ? Colors.white : AppColors.lightBlue,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.08),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  final docId = '${notification['docId'] ?? ''}';
                  if (docId.isNotEmpty) {
                    markNotificationRead(docId).then((_) {
                      if (mounted) setState(() {});
                    });
                  }
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.lightBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _iconFor(
                          '${notification['type'] ?? ''}',
                          title,
                        ),
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight:
                                  read ? FontWeight.w500 : FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (message.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              message,
                              style: const TextStyle(
                                color: AppColors.grey,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: 5),
                          Text(
                            _timeLabel(notification['createdAt']),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!read)
                      const Padding(
                        padding: EdgeInsets.only(left: 6, top: 6),
                        child: Icon(
                          Icons.circle,
                          size: 10,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Test phone notification',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () async {
              await NotificationService.instance.show(
                title: 'AquaLoop',
                body: 'Phone notifications are working. Check the status bar.',
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Test notification sent')),
              );
            },
          ),
          if (notifications.isNotEmpty)
            IconButton(
              tooltip: 'Clear all',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Clear notifications?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await clearNotifications();
                  if (mounted) setState(() {});
                }
              },
            ),
        ],
      ),
      body: body,
    );
  }
}
