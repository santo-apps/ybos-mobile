import 'dart:async';

import '../core/network/api_client.dart';
import '../models/notification_model.dart';
import 'base_provider.dart';

class NotificationProvider extends BaseDomainProvider {
  NotificationProvider(super.apiClient);

  List<NotificationModel> _notifications = const [];
  List<NotificationModel> _projectNotifications = const [];
  Timer? _pollTimer;

  List<NotificationModel> get notifications => _notifications;
  List<NotificationModel> get projectNotifications => _projectNotifications;

  int get unreadCount => _notifications.where((n) => !n.read).length;

  @override
  void resetState() {
    _stopPolling();
    _notifications = const [];
    _projectNotifications = const [];
  }

  void startPolling({Duration interval = const Duration(seconds: 45)}) {
    _stopPolling();
    _pollTimer = Timer.periodic(interval, (_) {
      if (auth?.isAuthenticated == true) {
        fetchNotifications(silent: true);
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    if (auth?.isAuthenticated != true) return;
    await runSafe(
      () async {
        final res = await apiClient.get('/api/notifications');
        final list = ApiClient.extractList(res, preferredKeys: ['notifications']);
        _notifications = list.map(NotificationModel.fromJson).toList();
      },
      setLoadingFlag: !silent,
    );
  }

  Future<void> fetchProjectNotifications() async {
    if (auth?.isAuthenticated != true) return;
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/notifications');
      final list = ApiClient.extractList(res, preferredKeys: ['notifications']);
      _projectNotifications = list.map(NotificationModel.fromJson).toList();
    });
  }

  /// Marks notification read for current actor ONLY (`readBy` tracked server-side).
  Future<bool> markRead(String notificationId) async {
    try {
      await apiClient.put('/api/notifications/$notificationId/read');
      _notifications = _notifications
          .map((n) => n.id == notificationId ? n.copyWith(read: true) : n)
          .toList();
      notifyListeners();
      return true;
    } catch (e) {
      setError(e);
      return false;
    }
  }

  /// Marks all visible notifications read for current actor ONLY.
  Future<bool> markAllRead() async {
    try {
      await apiClient.put('/api/notifications/read-all');
      _notifications = _notifications.map((n) => n.copyWith(read: true)).toList();
      notifyListeners();
      return true;
    } catch (e) {
      setError(e);
      return false;
    }
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }
}
