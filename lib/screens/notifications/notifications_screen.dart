import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final items = _unreadOnly
        ? provider.notifications.where((n) => !n.read).toList()
        : provider.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
        actions: [
          if (provider.unreadCount > 0)
            TextButton.icon(
              onPressed: () => provider.markAllRead(),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Mark All Read'),
            ),
        ],
      ),
      body: Column(
        children: [
          PremiumTabBar(
            labels: [
              'All (${provider.notifications.length})',
              'Unread (${provider.unreadCount})',
            ],
            selectedIndex: _unreadOnly ? 1 : 0,
            onSelected: (idx) => setState(() => _unreadOnly = idx == 1),
          ),
          const Divider(height: 1),
          if (provider.errorMessage != null)
            ErrorBanner(
              message: provider.errorMessage!,
              isForbidden: provider.isForbidden,
              onDismiss: provider.clearError,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchNotifications(),
              child: provider.isLoading && provider.notifications.isEmpty
                  ? const ShimmerListPlaceholder()
                  : items.isEmpty
                      ? EmptyStateView(
                          icon: Icons.notifications_none_rounded,
                          title: _unreadOnly
                              ? 'All caught up'
                              : 'No notifications yet',
                          subtitle:
                              'Role-scoped alerts across HR, reimbursements, and project workflows will appear here.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final primary =
                                Theme.of(context).colorScheme.primary;
                            return FadeSlideIn(
                              child: PremiumSurfaceCard(
                                backgroundColor: item.read
                                    ? Colors.white
                                    : const Color(0xFFF5F8FF),
                                borderColor: item.read
                                    ? AppTheme.cardBorder
                                    : primary.withValues(alpha: 0.25),
                                padding: const EdgeInsets.all(14),
                                onTap: item.read
                                    ? null
                                    : () => provider.markRead(item.id),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: item.read
                                            ? AppTheme.surfaceSubtle
                                            : primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        item.read
                                            ? Icons.notifications_none_rounded
                                            : Icons
                                                .notifications_active_rounded,
                                        size: 20,
                                        color: item.read
                                            ? AppTheme.textMuted
                                            : primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title.isNotEmpty
                                                      ? item.title
                                                      : 'Notification',
                                                  style: TextStyle(
                                                    fontWeight: item.read
                                                        ? FontWeight.w500
                                                        : FontWeight.w700,
                                                    fontSize: 14,
                                                    color: AppTheme.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (!item.read)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (item.message.isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 4),
                                              child: Text(
                                                item.message,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppTheme.textSecondary,
                                                  height: 1.35,
                                                ),
                                              ),
                                            ),
                                          if (item.createdAt.isNotEmpty ||
                                              item.module.isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 8),
                                              child: Row(
                                                children: [
                                                  if (item.module.isNotEmpty) ...[
                                                    StatusBadge(
                                                      label: item.module,
                                                    ),
                                                    const SizedBox(width: 8),
                                                  ],
                                                  if (item.createdAt.isNotEmpty)
                                                    Expanded(
                                                      child: Text(
                                                        item.createdAt,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: AppTheme
                                                              .textMuted,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
